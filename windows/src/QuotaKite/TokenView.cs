namespace QuotaKite;

/// Hovering over the chart temporarily switches the summary and table to one day.
internal sealed class TokenView
{
    private const float ChartTop = 104, Chart = 64, Table = 200, Row = 32;
    private static readonly RectangleF ChartFrame = new(Canvas.Margin, ChartTop, Canvas.Width - Canvas.Margin * 2, Chart);
    private int? hoveredDay;
    /// The title also acts as a back button.
    public static readonly RectangleF BackButton = new(6, 8, 150, 32);

    public TokenStats Stats = new();
    public bool IsScanning;

    public static string Name(Provider provider) => provider switch { Provider.Claude => "Claude Code", _ => provider.Name() };

    public bool Hover(PointF? point)
    {
        var index = point is { } p && ChartFrame.Contains(p) && Stats.Days.Count != 0
            ? TokenChart.IndexAt(p.X - ChartFrame.Left, ChartFrame.Width) : null;
        if (index == hoveredDay) return false;
        hoveredDay = index;
        return true;
    }

    /// Show when records start for tools with fewer than 30 days of history.
    private List<string> Notes(DateTimeOffset now)
    {
        var start = TokenStats.Day(TokenStats.Span - 1, now);
        var partial = Stats.Providers.Select(provider => (provider, day: Stats.FirstDay(provider)!)).Where(x => string.CompareOrdinal(x.day, start) > 0).Select(x => Name(x.provider) + " " + ShortDay(x.day));
        return [L("Approximate. Includes context re-read from the cache.", "大致数字，包含从缓存重读的上下文。"),
            .. partial.Chunk(3).Select((names, index) => (index == 0 ? L("Records start: ", "最早记录：") : "") + string.Join(L(", ", "，"), names))];
    }
    /// 2026-12-05 → 12/5
    private static string ShortDay(string day) => $"{int.Parse(day[5..7])}/{int.Parse(day[8..])}";

    public int Height(DateTimeOffset now) => (int)Math.Ceiling(Stats.Providers.Count == 0 ? Canvas.Header + 44 : Table + 22 + Stats.Providers.Count * Row + 10 + Notes(now).Count * 15 + 12);

    public string Description(DateTimeOffset now) => Stats.Providers.Count == 0 ? L("No data", "无数据") : string.Join("; ", Stats.Providers.Select(provider => Name(provider) + " "
        + string.Join(", ", new[] { (L("today", "今天"), 1), (L("7 days", "7 天"), 7), (L("30 days", "30 天"), TokenStats.Span) }.Select(x => $"{x.Item1} {Format.Short(Stats.Total(provider, x.Item2, now).All)}"))));

    public void Draw(Graphics graphics, Theme theme, float scale, DateTimeOffset now) => new Painter(this, graphics, theme, scale, now).Draw();

    private sealed class Painter(TokenView view, Graphics graphics, Theme theme, float scale, DateTimeOffset now) : Canvas(graphics, theme, scale)
    {
        public void Draw()
        {
            using (var pen = Round(Theme.Secondary, 1.6f)) Graphics.DrawLines(pen, [new PointF(Left + 5, 19), new(Left, 24), new(Left + 5, 29)]);
            String(L("Token Usage", "Token 用量"), Left + 16, 13, 14, true, Theme.Primary);
            var providers = view.Stats.Providers;
            if (providers.Count == 0)
            {
                String(view.IsScanning ? L("Counting…", "正在统计…") : L("No token records found in the last 30 days", "近 30 天没有找到 Token 记录"), Left, Header + 8, 12, false, Theme.Secondary, limit: Right - Left);
                return;
            }
            if (view.IsScanning) String(L("Updating…", "统计中…"), MenuButton.X - 4, 16, 11, false, Theme.Secondary, alignRight: true);

            var chart = new TokenChart(view.Stats, now);
            var selection = view.hoveredDay is { } hovered ? chart.Days[hovered] : null;
            var day = selection ?? chart.Days[^1];
            var missing = selection != null && day.Amounts.Count == 0;
            var total = missing ? "—" : selection == null || day.Total.All >= 10_000_000_000 ? Format.Short(day.Total.All) : day.Total.All.ToString("N0", System.Globalization.CultureInfo.InvariantCulture);
            var size = selection == null ? 26 : total.Length > 11 ? 16 : 20;
            var width = String(total, Left, Header + 24 - size, size, true, Theme.Primary, limit: 150);
            String(selection?.Date ?? L("today", "今天"), Left + width + 7, Header + 12, 12, false, selection == null ? Theme.Secondary : Theme.Readable(Theme.Blue));
            var cache = Format.Short(day.Total.Cached);
            var cacheNote = missing ? L("No records", "暂无记录") : L($"{cache} from cache", $"其中缓存 {cache}");
            String(cacheNote, Right, Header + 13, 11, false, Theme.Secondary, alignRight: true, limit: 103);
            DrawChart(chart);

            float[] columns = [Right - 128, Right - 62, Right];
            string[] titles = selection == null ? [L("Today", "今天"), L("7 days", "7 天"), L("30 days", "30 天")]
                                                : [L("Total", "合计"), L("New", "新增"), L("Cached", "缓存")];
            foreach (var (index, title) in titles.Index()) String(title, columns[index], Table, 10.5f, false, Theme.Secondary, alignRight: true);
            var y = Table + 22;
            foreach (var provider in providers)
            {
                Line(y - 2);
                Icon(provider, new RectangleF(Left, y + 4, 22, 22));
                String(Name(provider), Left + 30, y + 6, 12.5f, false, Theme.Primary);
                long?[] counts;
                if (selection != null)
                    counts = selection.Amounts.TryGetValue(provider, out var tokens) ? [tokens.All, tokens.New, tokens.Cached] : [null, null, null];
                else
                    counts = [view.Stats.Total(provider, 1, now).All, view.Stats.Total(provider, 7, now).All, view.Stats.Total(provider, TokenStats.Span, now).All];
                foreach (var (index, count) in counts.Index())
                {
                    String(count is { } value ? Format.Short(value) : "—", columns[index], y + 6, 12.5f, index == 0, count is null or 0 ? Theme.Tertiary : Theme.Primary, alignRight: true);
                }
                y += Row;
            }
            y += 8;
            foreach (var note in view.Notes(now)) { String(note, Left, y, 10.5f, false, Theme.Tertiary, limit: Right - Left); y += 15; }
        }

        private void DrawChart(TokenChart chart)
        {
            var values = chart.Days.Select(day => day.Total.All).ToArray();
            var top = values.Max();
            float step = TokenChart.Step(ChartFrame.Width), bottom = ChartFrame.Bottom;
            foreach (var (index, value) in values.Index())
            {
                var height = top == 0 ? 2 : Math.Max(2, Chart * value / top);
                var bar = new RectangleF(Left + index * step, bottom - height, step - TokenChart.Gap, height);
                if (view.hoveredDay == index) Fill(Theme.Mix(Theme.Background, Theme.Blue, 0.13), new RectangleF(bar.X, ChartTop, bar.Width, Chart), 3);
                var selected = index == (view.hoveredDay ?? TokenChart.Count - 1);
                Fill(value == 0 ? Theme.Track : selected ? Theme.Blue : Theme.Mix(Theme.Background, Theme.Blue, 0.5), bar, Math.Min(2.5f, height / 2));
                if (view.hoveredDay != null || top == 0 || index == TokenChart.Count - 1 || Array.IndexOf(values, top) != index) continue;
                var label = Format.Short(value);
                var size = Measure(label, 10, false);
                String(label, Math.Clamp(bar.X + (bar.Width - size) / 2, Left, Right - size), bar.Y - 15, 10, false, Theme.Secondary);
            }
            String(ShortDay(chart.Days[0].Date), Left, bottom + 4, 10, false, Theme.Tertiary);
            String(L("Today", "今天"), Right, bottom + 4, 10, false, Theme.Tertiary, alignRight: true);
        }
    }
}
