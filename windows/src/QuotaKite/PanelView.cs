using System.Drawing.Drawing2D;

namespace QuotaKite;

/// Quota panel content and hit targets
internal sealed class PanelView
{
    private const float Margin = Canvas.Margin, Header = Canvas.Header, Product = 54, Line = 21, AccountLine = 20, Indent = 36;

    public IReadOnlyList<Row> Rows = [];
    public bool IsLoaded = true, IsRefreshing;
    public bool ShowsTokens;
    /// Today's token count for products without quota readings.
    public IReadOnlyDictionary<Provider, long> TokensToday = new Dictionary<Provider, long>();
    /// Products start collapsed each time the panel opens.
    public readonly HashSet<Provider> Expanded = [];
    public Provider? Focused;
    private readonly List<(RectangleF Bounds, Window Window)> resetTargets = [];
    public Window? ResetAt(PointF point) => resetTargets.Find(target => target.Bounds.Contains(point)).Window;

    public static readonly RectangleF RefreshButton = new(Canvas.Width - Margin - 54, 11, 28, 26);
    public static readonly RectangleF TokensButton = new(Canvas.Width - Margin - 84, 11, 28, 26);
    /// Offer manual setup if no tools were found.
    public static readonly RectangleF AddButton = new(Margin, Header + 34, 116, 26);
    public bool IsEmpty => IsLoaded && Rows.Count == 0;

    public sealed record Section(Provider Provider, List<Row> Rows, float Y, float Height);
    public List<Section> Sections
    {
        get
        {
            var y = Header;
            var list = new List<Section>();
            foreach (var group in Rows.GroupBy(row => row.Account.Provider).OrderBy(group => group.Key))
            {
                var rows = group.ToList();
                var height = Product;
                if (Expanded.Contains(group.Key)) height += rows.Sum(row => AccountLine + Math.Max(1, row.Windows.Count()) * Line) + (rows.Count - 1) * 8 + 10;
                list.Add(new(group.Key, rows, y, height));
                y += height;
            }
            return list;
        }
    }
    public int Height => (int)Math.Ceiling(Sections is [.., var last] ? last.Y + last.Height + 4 : Header + (IsEmpty ? 76 : 48));
    public Provider? ProductAt(PointF point) => Sections.FirstOrDefault(section => point.Y >= section.Y && point.Y < section.Y + Product)?.Provider;
    public void Toggle(Provider provider) { if (!Expanded.Remove(provider)) Expanded.Add(provider); }

    // Drawing

    public void Draw(Graphics graphics, Theme theme, float scale, DateTimeOffset now) => new Painter(this, graphics, theme, scale, now).Draw();

    private sealed class Painter(PanelView view, Graphics graphics, Theme theme, float scale, DateTimeOffset now) : Canvas(graphics, theme, scale)
    {
        public void Draw()
        {
            view.resetTargets.Clear();
            var sections = view.Sections;
            var logo = new RectangleF(Left - 2, 14, 20, 20);
            if (BrandIcon != null) Graphics.DrawImage(BrandIcon, logo);
            var titleX = BrandIcon == null ? Left : logo.Right + 2;
            var title = String("QuotaKite", titleX, 14, 13, true, Theme.Primary);
            RefreshSymbol(view.IsRefreshing ? Theme.Separator : Theme.Secondary);
            if (view.ShowsTokens)
            {
                Fill(Theme.Mix(Theme.Background, Theme.Blue, 0.12), RectangleF.Inflate(TokensButton, -2, -1), 6);
                foreach (var (index, height) in new[] { 7f, 13f, 10f }.Index())
                    Fill(Theme.Blue, new RectangleF(TokensButton.X + 7 + index * 5, 30.5f - height, 3.5f, height), 1);
            }
            Overview(titleX + title + 6, (view.ShowsTokens ? TokensButton : RefreshButton).X - 6);
            if (sections.Count == 0) String(view.IsLoaded ? L("No signed-in AI tools were detected on this PC.", "没有在本机检测到已登录的 AI 工具") : L("Loading…", "正在读取…"), Left, Header + 10, 12, false, Theme.Secondary, limit: Right - Left);
            if (view.IsEmpty)
            {
                Fill(Theme.Track, AddButton, 6);
                var label = L("Add Manually…", "手动添加…");
                String(label, AddButton.X + (AddButton.Width - Measure(label, 12, false)) / 2, AddButton.Y + 5, 12, false, Theme.Primary);
            }

            foreach (var section in sections)
            {
                if (view.Focused == section.Provider) Fill(Theme.Hover, new RectangleF(6, section.Y + 3, Canvas.Width - 12, Product - 6), 6);
                Line(section.Y);
                DrawProduct(section);
                if (!view.Expanded.Contains(section.Provider)) continue;
                var y = section.Y + Product;
                foreach (var (index, row) in section.Rows.Index())
                {
                    if (index > 0) y += 8;
                    if (row.Account.IsCurrent) Fill(Theme.Green, new RectangleF(Left + Indent, y + 6.5f, 5, 5), 2.5f);
                    Status(row, Left + Indent + (row.Account.IsCurrent ? 10 : 0), y + 1);
                    y += AccountLine;
                    if (!row.Windows.Any())
                    {
                        String(row.Error?.Text ?? L("Loading…", "正在读取…"), Left + Indent, y + 2, 11, false, Theme.Tertiary, limit: Right - Left - Indent);
                        y += PanelView.Line;
                    }
                    foreach (var window in row.Windows) { DrawWindow(window, row, y); y += PanelView.Line; }
                }
            }
        }

        /// Quota counts also serve as the color legend.
        private void Overview(float left, float right)
        {
            if (view.IsRefreshing) { String(L("Refreshing…", "刷新中…"), right, 16, 11, false, Theme.Secondary, alignRight: true); return; }
            var windows = view.Rows.SelectMany(row => row.Windows).ToList();
            int idle = windows.Count(w => w.IsIdle(now)), ending = windows.Count(w => w.IsEnding(now)), high = windows.Count(w => w.IsHigh(now));
            var largest = idle > 0 && ending > 0 && high > 0 ? Math.Max(idle, Math.Max(ending, high)) : 0;
            (string Name, int Count, TagKind Kind)[] counts = [
                ("0%", idle, TagKind.Idle),
                (L(largest >= 10 ? "Soon" : "Resets soon", largest >= 100 ? "重置" : "快重置"), ending, TagKind.Ending),
                (L("Low", largest >= 100 ? "将尽" : "快用完"), high, TagKind.High)
            ];
            var (size, inset, gap) = largest switch
            {
                0 => (11f, 9, 10),
                >= 10 => (9.5f, 8, 4),
                _ when Text.Current == Language.En => (10f, 8, 4),
                _ => (10.5f, 8, 8)
            };
            var edge = right;
            foreach (var (name, count, kind) in counts)
            {
                if (count == 0) continue;
                if (edge - inset <= left) break;
                edge -= String($"{name} {count}", edge, 16, size, false, Theme.Secondary, alignRight: true, limit: edge - left - inset) + inset;
                Fill(Theme.Of(kind), new RectangleF(edge, 21, 6, 6), 3);
                edge -= gap;
            }
        }

        /// The right side summarizes the window closest to its limit.
        private void DrawProduct(Section section)
        {
            float y = section.Y, x = Left + Indent, edge = Right - 17;
            var summary = new Summary(section.Rows, now);
            Icon(section.Provider, new RectangleF(Left, y + 15, 24, 24));
            var name = String(section.Provider.Name(), x, y + 8, 13, true, Theme.Primary);
            if (section.Rows.Count > 1) String(L($"{section.Rows.Count} accounts", $"{section.Rows.Count} 个账户"), x + name + 6, y + 10.5f, 10.5f, false, Theme.Tertiary);
            Chevron(view.Expanded.Contains(section.Provider));

            float detail = 0;
            if (summary.Headline is var (window, used))
            {
                String($"{Format.Round(used)}%", edge, y + 6, 15, true, used >= 80 ? Theme.Readable(Theme.Tint(used)) : window.IsIdle(now) ? Theme.Readable(Theme.Green) : Theme.Primary, alignRight: true);
                detail = String(window.Label + " · " + Format.ResetText(window, now), edge, y + 29, 10.5f, false, Theme.Tertiary, alignRight: true, limit: 165);
                if (Format.ResetTime(window, now) != null)
                    view.resetTargets.Add((new RectangleF(edge - 165, y, 165, Product), window));
            }
            else if (view.TokensToday.TryGetValue(section.Provider, out var count) && section.Rows.All(row => row.Reading == null))
            {
                String(Format.Short(count), edge, y + 6, 15, true, Theme.Primary, alignRight: true);
                detail = String(L("tokens today", "今天的 Token"), edge, y + 29, 10.5f, false, Theme.Tertiary, alignRight: true);
            }
            else
            {
                var text = section.Rows.Any(row => row.Reading != null) ? L("Unlimited", "不限量") : section.Rows.Any(row => row.Error != null) ? L("No data", "无数据") : L("Loading…", "正在读取…");
                String(text, edge, y + 10, 12, false, Theme.Secondary, alignRight: true);
            }

            var tagX = x;
            foreach (var tag in summary.Tags)
            {
                var width = Measure(tag.Text, 10, false) + 11;
                if (tagX + width > edge - detail - 6) break;
                Fill(Theme.Mix(Theme.Background, Theme.Of(tag.Kind), 0.18), new RectangleF(tagX, y + 28, width, 17), 4.5f);
                String(tag.Text, tagX + 5.5f, y + 29.5f, 10, false, Theme.Readable(Theme.Of(tag.Kind)));
                tagX += width + 5;
            }
            if (summary.Tags.Count == 0) String(section.Rows.Count == 1 ? section.Rows[0].Name : L("All good", "状态正常"), x, y + 29, 10.5f, false, Theme.Tertiary, limit: edge - detail - 8 - x);

            void Chevron(bool open)
            {
                using var pen = Round(Theme.Secondary, 1.5f);
                float cx = Right - 4, cy = y + 27;
                Graphics.DrawLines(pen, open ? [new(cx - 4, cy - 2), new(cx, cy + 2), new(cx + 4, cy - 2)] : [new PointF(cx - 2, cy - 4), new(cx + 2, cy), new(cx - 2, cy + 4)]);
            }
        }

        /// Plan and account on the left, last update or error on the right.
        private void Status(Row row, float x, float y)
        {
            float used = 0;
            if (row.Reading is { } reading)
            {
                var note = Format.Ago(reading.At, now);
                if (row.IsStale) note += row.Error == null ? L(", may be outdated", "，可能已变") : L(", ", "，") + row.Error.Text;
                used = String(note, Right, y, 10.5f, false, row.IsStale ? Theme.Readable(Theme.Orange) : Theme.Tertiary, alignRight: true, limit: 175);
            }
            String(string.Join(" · ", new[] { row.Reading?.Plan, row.Name }.Where(text => !string.IsNullOrEmpty(text))), x, y, 11, false, Theme.Secondary, limit: Right - x - used - 8);
        }

        private void DrawWindow(Window window, Row row, float y)
        {
            var grouped = row.Windows.Any(w => w.Group != null);
            float x = Left + Indent, bar = x + (grouped ? 92 : 56), percent = Right - 136;
            String(Format.CompactLabel(window), x, y + 2, grouped ? 10.5f : 11, false, Theme.Secondary, limit: bar - x - 4);
            if (window.Current(now) is not { } current) { String(window.UnlimitedText, bar, y + 2, 11, false, Theme.Secondary, limit: Right - bar); return; }
            var shown = Math.Clamp(current, 0, 100);
            var track = new RectangleF(bar, y + 7.5f, percent - 40 - bar, 5);
            Fill(Theme.Track, track, 2.5f);
            if (shown > 0)
            {
                track.Width = Math.Max(5, track.Width * (float)shown / 100);
                Fill(Theme.Mix(Theme.Track, Theme.Tint(shown), row.Account.IsCurrent && !row.IsStale ? 1 : 0.6), track, 2.5f);
            }
            bool idle = window.IsIdle(now), ending = window.IsEnding(now);
            String($"{Format.Round(shown)}%", percent, y + 1.5f, 11.5f, true, idle ? Theme.Readable(Theme.Green) : row.IsStale ? Theme.Tertiary : shown >= 80 ? Theme.Readable(Theme.Tint(shown)) : Theme.Primary, alignRight: true);
            if (Format.ResetTime(window, now) is { } time)
            {
                String(time, Right - 65, y + 2, 10, false, Theme.Secondary, alignRight: true);
                view.resetTargets.Add((new RectangleF(x, y, Right - x, PanelView.Line), window));
            }
            String(Format.ResetText(window, now), Right, y + 2, 10.5f, ending, ending ? Theme.Readable(Theme.Purple) : Theme.Secondary, alignRight: true);
        }

        private void RefreshSymbol(Color color)
        {
            using var pen = Round(color, 1.6f);
            var circle = new RectangleF(RefreshButton.X + 8.5f, RefreshButton.Y + 7.5f, 11, 11);
            Graphics.DrawArc(pen, circle, -20, 290);
            float x = circle.Right - 0.4f, y = circle.Y + 3.6f;
            Graphics.DrawLines(pen, [new PointF(x + 0.4f, y - 4), new(x, y), new(x - 4, y)]);
        }
    }
}
