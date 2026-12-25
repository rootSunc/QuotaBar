using System.Drawing.Imaging;

namespace QuotaBar;

/// 调试用：`--once` 查询一次并打印（邮箱打码）；`--png <目录> [--zh]` 用示例数据导出托盘图标和面板的图片
internal static class Debug
{
    public static int Once()
    {
        // 窗口程序默认没有输出；从命令行启动时借用它的窗口，已重定向时直接写
        if (!Console.IsOutputRedirected) Native.AttachConsole(-1);
        using var output = new StreamWriter(Console.OpenStandardOutput(), new System.Text.UTF8Encoding(false)) { AutoFlush = true };
        output.WriteLine($"QuotaBar {Program.Version}");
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
        Row Make(Provider provider, string name, string? plan, (Kind, double?, double, string?)[] windows, bool current = true, double minutes = 1, Failure? error = null, bool stale = false) =>
            new(new(provider, name, name, null, current), name, current, new(windows.Select(w => new Window(w.Item1, w.Item2, now.AddHours(w.Item3), w.Item4, w.Item2 == null ? 50 : null)).ToArray(), now.AddMinutes(-minutes), plan), error, stale);
        return
        [
            Make(Provider.Claude, "work@example.com", "Team", [(Kind.FiveHour, 48, 2.4, null), (Kind.Weekly, 65, 73, null)], minutes: 0),
            Make(Provider.Claude, "me@example.com", "Pro", [(Kind.FiveHour, 0, 5, null), (Kind.Weekly, 33, 120, null)], current: false, minutes: 130),
            Make(Provider.Codex, "me@example.com", "Pro", [(Kind.FiveHour, 35, 0.7, null), (Kind.Weekly, 85, 60, null)]),
            Make(Provider.Cursor, "me@example.com", "Pro", [(Kind.Weekly, 70, 90, null), (Kind.Monthly, 0, 400, null)], minutes: 95, error: Failure.Offline, stale: true),
            Make(Provider.Antigravity, L("Default account", "默认账户"), null, [(Kind.FiveHour, 20, 3, "Gemini"), (Kind.Weekly, 96, 50, "Gemini"), (Kind.FiveHour, 40, -1, "Claude/GPT"), (Kind.Weekly, 0, 168, "Claude/GPT")]),
            Make(Provider.Copilot, "octocat", "Business", [(Kind.Monthly, null, 170, null)], minutes: 20),
        ];
    }

    public static int Render(string folder, bool chinese)
    {
        Text.Current = chinese ? Language.Zh : Language.En;
        Directory.CreateDirectory(folder);
        var now = DateTimeOffset.UtcNow;
        var rows = Demo(now);
        foreach (var theme in new[] { new Theme(false), new Theme(true) })
        {
            var name = theme.Dark ? "dark" : "light";
            foreach (var open in new[] { false, true })
            {
                var view = new PanelView { Rows = rows };
                if (open) view.Expanded.UnionWith(ProviderInfo.All);
                using var bitmap = new Bitmap(PanelView.Width * 2, view.Height * 2);
                using (var graphics = Graphics.FromImage(bitmap)) view.Draw(graphics, theme, 2, now);
                bitmap.Save(Path.Combine(folder, $"{(open ? "panel-expanded" : "panel")}-{name}.png"), ImageFormat.Png);
            }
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
