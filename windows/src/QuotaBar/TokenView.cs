namespace QuotaBar;

/// Token 用量面板：今天的合计、近 14 天柱状图、各产品今天 / 7 天 / 30 天
internal sealed class TokenView
{
    private const float ChartTop = 104, Chart = 64, Table = 200, Row = 32;
    private const int Bars = 14;
    /// 标题也能点
    public static readonly RectangleF BackButton = new(6, 8, 150, 32);

    public TokenStats Stats = new();
    public bool IsScanning;

    public static string Name(Provider provider) => provider switch { Provider.Claude => "Claude Code", Provider.Cursor => "Grok Bot", _ => provider.Name() };

    /// 记录不满 30 天的产品，标出从哪天开始
    private List<string> Notes(DateTimeOffset now)
    {
        var start = TokenStats.Day(TokenStats.Span - 1, now);
        var partial = Stats.Providers.Select(provider => (provider, day: Stats.FirstDay(provider)!)).Where(x => string.CompareOrdinal(x.day, start) > 0).Select(x => Name(x.provider) + " " + ShortDay(x.day));
        return [L("Approximate. Cached context isn't included in the totals.", "大致数字，合计不含从缓存重读的上下文。"),
            .. partial.Chunk(3).Select((names, index) => (index == 0 ? L("Records start: ", "最早记录：") : "") + string.Join(L(", ", "，"), names))];   // 每行最多三个
    }
    /// 2026-12-05 → 12/5
    private static string ShortDay(string day) => $"{int.Parse(day[5..7])}/{int.Parse(day[8..])}";

    public int Height(DateTimeOffset now) => (int)Math.Ceiling(Stats.Providers.Count == 0 ? Canvas.Header + 44 : Table + 22 + Stats.Providers.Count * Row + 10 + Notes(now).Count * 15 + 12);

    public string Description(DateTimeOffset now) => Stats.Providers.Count == 0 ? L("No data", "无数据") : string.Join("; ", Stats.Providers.Select(provider => Name(provider) + " "
        + string.Join(", ", new[] { (L("today", "今天"), 1), (L("7 days", "7 天"), 7), (L("30 days", "30 天"), TokenStats.Span) }.Select(x => $"{x.Item1} {Format.Short(Stats.Total(provider, x.Item2, now).New)}"))));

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

            var today = view.Stats.Total(null, 1, now);
            var width = String(Format.Short(today.New), Left, Header - 2, 26, true, Theme.Primary);
            String(L("today", "今天"), Left + width + 7, Header + 12, 12, false, Theme.Secondary);
            String(L($"+ {Format.Short(today.Cached)} cached", $"另有缓存 {Format.Short(today.Cached)}"), Right, Header + 13, 11, false, Theme.Tertiary, alignRight: true);
            DrawChart();

            float[] columns = [Right - 128, Right - 62, Right];
            foreach (var (index, title) in new[] { L("Today", "今天"), L("7 days", "7 天"), L("30 days", "30 天") }.Index()) String(title, columns[index], Table, 10.5f, false, Theme.Tertiary, alignRight: true);
            var y = Table + 22;
            foreach (var provider in providers)
            {
                Line(y - 2);
                Icon(provider, new RectangleF(Left, y + 4, 22, 22));
                String(Name(provider), Left + 30, y + 6, 12.5f, false, Theme.Primary);
                foreach (var (index, days) in new[] { 1, 7, TokenStats.Span }.Index())
                {
                    var count = view.Stats.Total(provider, days, now).New;
                    String(Format.Short(count), columns[index], y + 6, 12.5f, index == 0, count == 0 ? Theme.Tertiary : Theme.Primary, alignRight: true);
                }
                y += Row;
            }
            y += 8;
            foreach (var note in view.Notes(now)) { String(note, Left, y, 10.5f, false, Theme.Tertiary, limit: Right - Left); y += 15; }
        }

        private void DrawChart()
        {
            var values = Enumerable.Range(0, Bars).Select(index => view.Stats.Days.GetValueOrDefault(TokenStats.Day(Bars - 1 - index, now))?.Values.Sum(tokens => tokens.New) ?? 0).ToArray();
            var top = values.Max();
            float step = (Right - Left + 5) / Bars, bottom = ChartTop + Chart;
            foreach (var (index, value) in values.Index())
            {
                var height = top == 0 ? 2 : Math.Max(2, Chart * value / top);
                var bar = new RectangleF(Left + index * step, bottom - height, step - 5, height);
                Fill(value == 0 ? Theme.Track : index == Bars - 1 ? Theme.Blue : Theme.Mix(Theme.Background, Theme.Blue, 0.5), bar, Math.Min(2.5f, height / 2));
                // 只标最高的一天；今天的数字上面已有
                if (top == 0 || index == Bars - 1 || Array.IndexOf(values, top) != index) continue;
                var label = Format.Short(value);
                var size = Measure(label, 10, false);
                String(label, Math.Clamp(bar.X + (bar.Width - size) / 2, Left, Right - size), bar.Y - 15, 10, false, Theme.Secondary);
            }
            String(ShortDay(TokenStats.Day(Bars - 1, now)), Left, bottom + 4, 10, false, Theme.Tertiary);
            String(L("Today", "今天"), Right, bottom + 4, 10, false, Theme.Tertiary, alignRight: true);
        }
    }
}
