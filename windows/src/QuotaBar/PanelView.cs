using System.Drawing.Drawing2D;
using System.Drawing.Text;

namespace QuotaBar;

/// 面板的内容和点击区域。坐标都是 96 DPI 下的值，绘制时整体放大
internal sealed class PanelView
{
    public const int Width = 372;
    private const float Margin = 16, Header = 48, Product = 54, Line = 21, AccountLine = 20, Indent = 36;

    public IReadOnlyList<Row> Rows = [];
    public bool IsLoaded = true, IsRefreshing;
    /// 展开的产品。每次打开面板都从全部折叠开始
    public readonly HashSet<Provider> Expanded = [];
    public Provider? Focused;

    public static readonly RectangleF MenuButton = new(Width - Margin - 24, 11, 28, 26), RefreshButton = new(Width - Margin - 54, 11, 28, 26);
    private static readonly Dictionary<Provider, Image?> Icons = [];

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
    public int Height => (int)Math.Ceiling(Sections is [.., var last] ? last.Y + last.Height + 4 : Header + 48);
    public Provider? ProductAt(PointF point) => Sections.FirstOrDefault(section => point.Y >= section.Y && point.Y < section.Y + Product)?.Provider;
    public void Toggle(Provider provider) { if (!Expanded.Remove(provider)) Expanded.Add(provider); }

    // 绘制

    public void Draw(Graphics graphics, Theme theme, float scale, DateTimeOffset now) => new Canvas(this, graphics, theme, scale, now).Draw();

    private sealed class Canvas(PanelView view, Graphics graphics, Theme theme, float scale, DateTimeOffset now)
    {
        private const float Left = Margin, Right = PanelView.Width - Margin;

        public void Draw()
        {
            graphics.SmoothingMode = SmoothingMode.AntiAlias;
            graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;
            graphics.InterpolationMode = InterpolationMode.HighQualityBicubic;
            graphics.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            graphics.Clear(theme.Background);
            graphics.ScaleTransform(scale, scale);

            var sections = view.Sections;
            var title = String(L("AI Quotas", "AI 额度"), Left, 13, 14, true, theme.Primary);
            for (var i = 0; i < 3; i++) Fill(theme.Secondary, new RectangleF(MenuButton.X + 7 + i * 5.5f, 22.5f, 3, 3), 1.5f);
            RefreshSymbol(view.IsRefreshing ? theme.Separator : theme.Secondary);
            Overview(Left + title + 12, RefreshButton.X - 6);
            if (sections.Count == 0) String(view.IsLoaded ? L("No signed-in tools found. Add one from the ••• menu.", "没有找到已登录的服务，可从右上角菜单添加") : L("Loading…", "正在读取…"), Left, Header + 10, 12, false, theme.Secondary, limit: Right - Left);

            foreach (var section in sections)
            {
                if (view.Focused == section.Provider) Fill(theme.Hover, new RectangleF(6, section.Y + 3, PanelView.Width - 12, Product - 6), 6);
                using (var pen = new Pen(theme.Separator, 1 / scale)) graphics.DrawLine(pen, Left, section.Y, Right, section.Y);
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
                        String(row.Error?.Text ?? L("Loading…", "正在读取…"), Left + Indent, y + 2, 11, false, theme.Tertiary, limit: Right - Left - Indent);
                        y += Line;
                    }
                    foreach (var window in row.Windows) { DrawWindow(window, row, y); y += Line; }
                }
            }
        }

        /// 顶部汇总，同时说明各颜色的含义
        private void Overview(float x, float right)
        {
            if (view.IsRefreshing) { String(L("Refreshing…", "刷新中…"), right, 16, 11, false, theme.Secondary, alignRight: true); return; }
            var windows = view.Rows.SelectMany(row => row.Windows).ToList();
            var edge = right;
            foreach (var (name, count, kind) in new[] { ("0%", windows.Count(w => w.IsIdle(now)), TagKind.Idle), (L("Resets soon", "快重置"), windows.Count(w => w.IsEnding(now)), TagKind.Ending), (L("Low", "快用完"), windows.Count(w => w.IsHigh(now)), TagKind.High) })
            {
                var text = $"{name} {count}";
                if (count == 0 || edge - Measure(text, 11, false) - 10 < x) continue;
                edge -= String(text, edge, 16, 11, false, theme.Secondary, alignRight: true) + 9;
                Fill(Theme.Of(kind), new RectangleF(edge, 21, 6, 6), 3);
                edge -= 10;
            }
        }

        /// 产品行：名称和状态标签，右侧为最紧张的窗口
        private void DrawProduct(Section section)
        {
            float y = section.Y, x = Left + Indent, edge = Right - 17;
            var summary = new Summary(section.Rows, now);
            Icon(section.Provider, new RectangleF(Left, y + 15, 24, 24));
            var name = String(section.Provider.Name(), x, y + 8, 13, true, theme.Primary);
            if (section.Rows.Count > 1) String(L($"{section.Rows.Count} accounts", $"{section.Rows.Count} 个账户"), x + name + 6, y + 10.5f, 10.5f, false, theme.Tertiary);
            Chevron(view.Expanded.Contains(section.Provider));

            float detail = 0;
            if (summary.Headline is var (window, used))
            {
                String($"{Format.Round(used)}%", edge, y + 6, 15, true, used >= 80 ? theme.Readable(Theme.Tint(used)) : window.IsIdle(now) ? theme.Readable(Theme.Green) : theme.Primary, alignRight: true);
                detail = String(window.Label + " · " + Format.ResetText(window, now), edge, y + 29, 10.5f, false, theme.Tertiary, alignRight: true, limit: 165);
            }
            else
            {
                var text = section.Rows.Any(row => row.Reading != null) ? L("Unlimited", "不限量") : section.Rows.Any(row => row.Error != null) ? L("No data", "无数据") : L("Loading…", "正在读取…");
                String(text, edge, y + 10, 12, false, theme.Secondary, alignRight: true);
            }

            var tagX = x;
            foreach (var tag in summary.Tags)
            {
                var width = Measure(tag.Text, 10, false) + 11;
                if (tagX + width > edge - detail - 6) break;
                Fill(Theme.Mix(theme.Background, Theme.Of(tag.Kind), 0.18), new RectangleF(tagX, y + 28, width, 17), 4.5f);
                String(tag.Text, tagX + 5.5f, y + 29.5f, 10, false, theme.Readable(Theme.Of(tag.Kind)));
                tagX += width + 5;
            }
            if (summary.Tags.Count == 0) String(section.Rows.Count == 1 ? section.Rows[0].Name : L("All good", "状态正常"), x, y + 29, 10.5f, false, theme.Tertiary, limit: edge - detail - 8 - x);

            void Chevron(bool open)
            {
                using var pen = Round(theme.Secondary, 1.5f);
                float cx = Right - 4, cy = y + 27;
                graphics.DrawLines(pen, open ? [new(cx - 4, cy - 2), new(cx, cy + 2), new(cx + 4, cy - 2)] : [new PointF(cx - 2, cy - 4), new(cx + 2, cy), new(cx - 2, cy + 4)]);
            }
        }

        /// 左侧套餐和账户名，右侧数据时间或错误
        private void Status(Row row, float x, float y)
        {
            float used = 0;
            if (row.Reading is { } reading)
            {
                var note = Format.Ago(reading.At, now);
                if (row.IsStale) note += row.Error == null ? L(", may be outdated", "，可能已变") : L(", ", "，") + row.Error.Text;
                used = String(note, Right, y, 10.5f, false, row.IsStale ? theme.Readable(Theme.Orange) : theme.Tertiary, alignRight: true, limit: 175);
            }
            String(string.Join(" · ", new[] { row.Reading?.Plan, row.Name }.Where(text => !string.IsNullOrEmpty(text))), x, y, 11, false, theme.Secondary, limit: Right - x - used - 8);
        }

        private void DrawWindow(Window window, Row row, float y)
        {
            float x = Left + Indent, bar = x + (row.Windows.Any(w => w.Group != null) ? 118 : 56);
            String(window.Label, x, y + 2, 11, false, theme.Secondary);
            if (window.Current(now) is not { } current) { String(window.UnlimitedText, bar, y + 2, 11, false, theme.Secondary, limit: Right - bar); return; }
            var shown = Math.Clamp(current, 0, 100);
            var track = new RectangleF(bar, y + 7.5f, Right - 116 - bar, 5);
            Fill(theme.Track, track, 2.5f);
            if (shown > 0)
            {
                track.Width = Math.Max(5, track.Width * (float)shown / 100);
                Fill(Theme.Mix(theme.Track, Theme.Tint(shown), row.Account.IsCurrent && !row.IsStale ? 1 : 0.6), track, 2.5f);
            }
            bool idle = window.IsIdle(now), ending = window.IsEnding(now);
            String($"{Format.Round(shown)}%", Right - 74, y + 1.5f, 11.5f, true, idle ? theme.Readable(Theme.Green) : row.IsStale ? theme.Tertiary : shown >= 80 ? theme.Readable(Theme.Tint(shown)) : theme.Primary, alignRight: true);
            String(window.IsExpired(now) ? L("Refresh", "待刷新") : Format.ResetText(window, now), Right, y + 2, 10.5f, ending, ending ? theme.Readable(Theme.Purple) : theme.Tertiary, alignRight: true);
        }

        private void RefreshSymbol(Color color)
        {
            using var pen = Round(color, 1.6f);
            var circle = new RectangleF(RefreshButton.X + 8.5f, RefreshButton.Y + 7.5f, 11, 11);
            graphics.DrawArc(pen, circle, -20, 290);
            float x = circle.Right - 0.4f, y = circle.Y + 3.6f;
            graphics.DrawLines(pen, [new PointF(x + 0.4f, y - 4), new(x, y), new(x - 4, y)]);
        }

        private static Pen Round(Color color, float width) => new(color, width) { StartCap = LineCap.Round, EndCap = LineCap.Round, LineJoin = LineJoin.Round };

        private void Fill(Color color, RectangleF frame, float radius)
        {
            using var path = Shapes.Rounded(frame, radius);
            using var brush = new SolidBrush(color);
            graphics.FillPath(brush, path);
        }

        /// 取本机已装应用的图标；没装就画首字母
        private void Icon(Provider provider, RectangleF frame)
        {
            if (!Icons.TryGetValue(provider, out var icon)) Icons[provider] = icon = AppIcon(provider);
            if (icon != null) { graphics.DrawImage(icon, frame); return; }
            Fill(Color.FromArgb(108, 108, 112), RectangleF.Inflate(frame, -1, -1), 5);
            var letter = provider.Name()[..1];
            String(letter, frame.X + frame.Width / 2 - Measure(letter, 12, true) / 2, frame.Y + 3.5f, 12, true, Color.White);
        }

        private static readonly StringFormat Layout = new(StringFormat.GenericTypographic) { Trimming = StringTrimming.EllipsisCharacter, FormatFlags = StringFormatFlags.NoWrap | StringFormatFlags.MeasureTrailingSpaces };

        private static Font Font(float size, bool bold) => Fonts.Get(size, bold);
        private float Measure(string text, float size, bool bold) => graphics.MeasureString(text, Font(size, bold), 1000, Layout).Width;

        /// 返回占用的宽度
        private float String(string text, float x, float y, float size, bool bold, Color color, bool alignRight = false, float limit = 1000)
        {
            var natural = Measure(text, size, bold);
            var width = Math.Min(natural, limit);
            using var brush = new SolidBrush(color);
            var font = Font(size, bold);
            graphics.DrawString(text, font, brush, new RectangleF(alignRight ? x - width : x, y, natural <= limit ? width + 2 : width, font.GetHeight(96) + 2), Layout);
            return width;
        }
    }

    private static class Fonts
    {
        private static readonly Dictionary<(float, bool, Language), Font> Cache = [];
        /// 中文界面用微软雅黑 UI，与系统一致；粗体用 Semibold，更接近系统界面
        public static Font Get(float size, bool bold)
        {
            var key = (size, bold, Text.Current);
            if (Cache.TryGetValue(key, out var font)) return font;
            var family = Text.Current == Language.Zh ? "Microsoft YaHei UI" : bold ? "Segoe UI Semibold" : "Segoe UI";
            return Cache[key] = new Font(family, size, bold && Text.Current == Language.Zh ? FontStyle.Bold : FontStyle.Regular, GraphicsUnit.Pixel);
        }
    }

    private static Image? AppIcon(Provider provider)
    {
        string[] programs = provider switch
        {
            Provider.Claude => [@"AnthropicClaude\claude.exe"],
            Provider.Cursor => [@"Programs\cursor\Cursor.exe"],
            Provider.Antigravity => [@"Programs\Antigravity\Antigravity.exe"],
            Provider.Windsurf => [@"Programs\Devin\Devin.exe", @"Programs\Windsurf\Windsurf.exe"],
            Provider.Kiro => [@"Programs\Kiro\Kiro.exe"],
            _ => [],
        };
        var file = programs.Select(program => Path.Combine(Paths.Local, program)).FirstOrDefault(File.Exists);
        if (file == null) return null;
        try { using var icon = System.Drawing.Icon.ExtractIcon(file, 0, 64); return icon?.ToBitmap(); }
        catch (Exception e) when (e is IOException or ArgumentException) { return null; }
    }
}
