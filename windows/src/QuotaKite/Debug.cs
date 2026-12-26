using System.Drawing.Imaging;

namespace QuotaKite;

/// Use `--once` to print masked readings or `--png <folder> [--zh]` to export the tray icon and panels with sample data.
internal static class Debug
{
    public static int Once()
    {
        // Attach to the parent console only when output is not redirected.
        if (!Console.IsOutputRedirected) Native.AttachConsole(-1);
        using var output = new StreamWriter(Console.OpenStandardOutput(), new System.Text.UTF8Encoding(false)) { AutoFlush = true };
        output.WriteLine($"QuotaKite {Program.Version}");
        var settings = Settings.Load();
        foreach (var (provider, source) in Source.All)
        {
            var accounts = source.Discover(settings).DistinctBy(account => account.Key).ToList();
            if (accounts.Count == 0) output.WriteLine($"{provider.Name()}: not signed in");
            foreach (var account in accounts)
            {
                var reading = source.Local(account, settings, null);
                Failure? error = null;
                if (reading == null || DateTimeOffset.UtcNow - reading.At > source.MaxAge)
                {
                    var result = source.Remote(account);
                    (reading, error) = (result.Reading ?? reading, result.Error);
                }
                var windows = string.Join(" ", (reading?.Windows ?? []).Select(w => $"{w.Label}={(w.Used is { } used ? $"{used:0.0}%" : w.UnlimitedText)}"));
                output.WriteLine($"{provider.Name()} [{account.Label[..Math.Min(2, account.Label.Length)]}***] {reading?.Plan ?? "-"} {windows} {(reading == null ? "no data" : Format.Ago(reading.At, DateTimeOffset.UtcNow))} {error?.Text}");
            }
        }
        return 0;
    }

    private static List<Row> Demo(DateTimeOffset now)
    {
        Row Make(Provider provider, string name, string? plan, (Kind, double?, double, string?)[] windows, bool current = true, double minutes = 1) =>
            new(new(provider, name, name, null, current), name, current, new(windows.Select(w => new Window(w.Item1, w.Item2, now.AddHours(w.Item3), w.Item4, w.Item2 == null ? 50 : null)).ToArray(), now.AddMinutes(-minutes), plan));
        return
        [
            Make(Provider.Claude, "work@example.com", "Team", [(Kind.FiveHour, 48, 2.4, null), (Kind.Weekly, 65, 73, null)], minutes: 0),
            Make(Provider.Claude, "me@example.com", "Pro", [(Kind.FiveHour, 0, 5, null), (Kind.Weekly, 33, 120, null)], current: false, minutes: 130),
            Make(Provider.Codex, "me@example.com", "Pro", [(Kind.FiveHour, 35, 0.7, null), (Kind.Weekly, 85, 60, null)]),
            Make(Provider.Cursor, "me@example.com", "Pro", [(Kind.Weekly, 70, 90, null), (Kind.Monthly, 0, 400, null)]),
            Make(Provider.Antigravity, L("Default account", "默认账户"), null, [(Kind.FiveHour, 20, 3, "Gemini"), (Kind.Weekly, 96, 50, "Gemini"), (Kind.FiveHour, 0, 5, "Claude/GPT"), (Kind.Weekly, 0, 168, "Claude/GPT")]),
            Make(Provider.Kimi, L("Default account", "默认账户"), null, [(Kind.FiveHour, 42, 1.6, null), (Kind.Weekly, 58, 100, null)], minutes: 6),
            new(new(Provider.WorkBuddy, "demo", "WorkBuddy", null, true), "WorkBuddy", true, null, Failure.TokensOnly),
        ];
    }

    /// Daily usage in millions, starting with today. Match the macOS demo.
    private static TokenStats DemoTokens(DateTimeOffset now)
    {
        var stats = new TokenStats();
        foreach (var (provider, values) in new (Provider, double[])[]
        {
            (Provider.Claude, [18, 24, 14, 9, 3, 11, 16, 12, 8, 5, 2, 7, 13, 10]), (Provider.Codex, [7, 15, 12, 6, 0, 4, 9, 8, 3]),
            (Provider.Cursor, [2, 1, 3, 0, 0, 2]), (Provider.Kimi, [3, 5, 2, 4, 1]), (Provider.WorkBuddy, [1.4, 0.8, 2.1, 0, 0.6, 1.2]),
        })
            foreach (var (back, value) in values.Index())
            {
                var name = TokenStats.Day(back, now);
                if (!stats.Days.TryGetValue(name, out var day)) stats.Days[name] = day = [];
                day[provider] = new((long)(value * 5e4), (long)(value * 95e4));
            }
        return stats;
    }

    private static void Save(int height, string file, Action<Graphics> draw)
    {
        using var bitmap = new Bitmap(Canvas.Width * 2, height * 2);
        using (var graphics = Graphics.FromImage(bitmap)) draw(graphics);
        bitmap.Save(file, ImageFormat.Png);
    }

    public static int Render(string folder, bool chinese)
    {
        Text.Current = chinese ? Language.Zh : Language.En;
        Directory.CreateDirectory(folder);
        var now = DateTimeOffset.UtcNow;
        var rows = Demo(now);
        var tokens = new TokenView { Stats = DemoTokens(now) };
        foreach (var theme in new[] { new Theme(false), new Theme(true) })
        {
            var name = theme.Dark ? "dark" : "light";
            foreach (var open in new[] { false, true })
            {
                var view = new PanelView { Rows = rows, ShowsTokens = true, TokensToday = tokens.Stats.Today(now) };
                if (open) view.Expanded.UnionWith(ProviderInfo.All);
                Save(view.Height, Path.Combine(folder, $"{(open ? "panel-expanded" : "panel")}-{name}.png"), graphics => view.Draw(graphics, theme, 2, now));
            }
            Save(tokens.Height(now), Path.Combine(folder, $"tokens-{name}.png"), graphics => tokens.Draw(graphics, theme, 2, now));
            // Preview the previous day using the same hit testing as the live chart.
            tokens.Hover(new PointF(322, 120));
            Save(tokens.Height(now), Path.Combine(folder, $"tokens-hover-{name}.png"), graphics => tokens.Draw(graphics, theme, 2, now));
            tokens.Hover(null);
            var empty = new PanelView { ShowsTokens = true };
            Save(empty.Height, Path.Combine(folder, $"empty-{name}.png"), graphics => empty.Draw(graphics, theme, 2, now));
            foreach (var size in new[] { 16, 32 })
            {
                using var sheet = new Bitmap(size * 3, size * 3 / 2);
                using (var graphics = Graphics.FromImage(sheet))
                {
                    graphics.Clear(theme.Dark ? Color.FromArgb(32, 32, 32) : Color.FromArgb(238, 238, 238));
                    foreach (var (update, x) in new[] { ((string?)null, size / 4), ("9.9.9", size * 7 / 4) })
                    {
                        using var icon = TrayIcon.Draw(TrayStatus.From(rows, update, now), theme, size);
                        graphics.DrawImageUnscaled(icon, x, size / 4);
                    }
                }
                sheet.Save(Path.Combine(folder, $"tray-{size}-{name}.png"), ImageFormat.Png);
            }
        }
        return 0;
    }
}
