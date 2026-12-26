using System.Drawing.Drawing2D;
using System.Drawing.Text;

namespace QuotaKite;

/// Panel drawing primitives use 96 DPI coordinates and scale at render time.
internal abstract class Canvas
{
    public const int Width = 372;
    public const float Margin = 16, Header = 48;
    protected const float Left = Margin, Right = Width - Margin;
    /// Both panels share the menu button in the top right.
    public static readonly RectangleF MenuButton = new(Width - Margin - 24, 11, 28, 26);

    protected readonly Graphics Graphics;
    protected readonly Theme Theme;
    protected readonly float Scale;
    private static readonly Dictionary<Provider, Image?> Icons = [];
    internal static readonly Image? BrandIcon = ExecutableIcon(Application.ExecutablePath);

    protected Canvas(Graphics graphics, Theme theme, float scale)
    {
        (Graphics, Theme, Scale) = (graphics, theme, scale);
        graphics.SmoothingMode = SmoothingMode.AntiAlias;
        graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;
        graphics.InterpolationMode = InterpolationMode.HighQualityBicubic;
        graphics.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
        graphics.Clear(theme.Background);
        graphics.ScaleTransform(scale, scale);
        for (var i = 0; i < 3; i++) Fill(theme.Secondary, new RectangleF(MenuButton.X + 7 + i * 5.5f, 22.5f, 3, 3), 1.5f);
    }

    protected void Line(float y) { using var pen = new Pen(Theme.Separator, 1 / Scale); Graphics.DrawLine(pen, Left, y, Right, y); }

    protected static Pen Round(Color color, float width) => new(color, width) { StartCap = LineCap.Round, EndCap = LineCap.Round, LineJoin = LineJoin.Round };

    protected void Fill(Color color, RectangleF frame, float radius)
    {
        using var path = Shapes.Rounded(frame, radius);
        using var brush = new SolidBrush(color);
        Graphics.FillPath(brush, path);
    }

    /// Use a bundled official icon when we have one. Otherwise take the installed app icon, or draw a letter.
    protected void Icon(Provider provider, RectangleF frame)
    {
        if (!Icons.TryGetValue(provider, out var icon)) Icons[provider] = icon = BundledIcon(provider) ?? AppIcon(provider);
        if (icon != null) { Graphics.DrawImage(icon, frame); return; }
        Fill(Color.FromArgb(108, 108, 112), RectangleF.Inflate(frame, -1, -1), 5);
        var letter = provider.Name()[..1];
        String(letter, frame.X + frame.Width / 2 - Measure(letter, 12, true) / 2, frame.Y + 3.5f, 12, true, Color.White);
    }

    private static readonly StringFormat Layout = new(StringFormat.GenericTypographic) { Trimming = StringTrimming.EllipsisCharacter, FormatFlags = StringFormatFlags.NoWrap | StringFormatFlags.MeasureTrailingSpaces };

    private static Font Font(float size, bool bold) => Fonts.Get(size, bold);
    protected float Measure(string text, float size, bool bold) => Graphics.MeasureString(text, Font(size, bold), 1000, Layout).Width;

    /// 返回占用的宽度
    protected float String(string text, float x, float y, float size, bool bold, Color color, bool alignRight = false, float limit = 1000)
    {
        var natural = Measure(text, size, bold);
        var width = Math.Min(natural, limit);
        using var brush = new SolidBrush(color);
        var font = Font(size, bold);
        Graphics.DrawString(text, font, brush, new RectangleF(alignRight ? x - width : x, y, natural <= limit ? width + 2 : width, font.GetHeight(96) + 2), Layout);
        return width;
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

    /// Match the provider identifiers used by the README and macOS.
    private static Image? BundledIcon(Provider provider)
    {
        var name = provider switch
        {
            Provider.Codex => "openai",
            Provider.WorkBuddy => "workBuddy",
            Provider.OpenCodeGo => "openCodeGo",
            _ => provider.ToString().ToLowerInvariant(),
        };
        var path = Path.Combine(AppContext.BaseDirectory, "ProviderIcons", name + ".png");
        if (!File.Exists(path)) return null;
        try
        {
            using var stream = File.OpenRead(path);
            using var image = Image.FromStream(stream);
            return new Bitmap(image);
        }
        catch (Exception e) when (e is IOException or ArgumentException or OutOfMemoryException) { return null; }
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
        return file == null ? null : ExecutableIcon(file);
    }

    private static Image? ExecutableIcon(string file)
    {
        try { using var icon = System.Drawing.Icon.ExtractIcon(file, 0, 64); return icon?.ToBitmap(); }
        catch (Exception e) when (e is IOException or ArgumentException) { return null; }
    }
}
