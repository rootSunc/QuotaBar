using Microsoft.Win32;

namespace QuotaKite;

/// 面板和托盘的颜色。Windows 的应用和任务栏可以分别设成深色或浅色
internal sealed record Theme(bool Dark)
{
    private static bool IsDark(string name) => Registry.GetValue(@"HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", name, 1) is 0;
    public static Theme Apps => new(IsDark("AppsUseLightTheme"));
    public static Theme Taskbar => new(IsDark("SystemUsesLightTheme"));

    public Color Background => Dark ? Color.FromArgb(39, 39, 41) : Color.FromArgb(247, 247, 248);
    public Color Border => Dark ? Color.FromArgb(66, 66, 69) : Color.FromArgb(212, 212, 216);
    public Color Separator => Dark ? Color.FromArgb(60, 60, 63) : Color.FromArgb(224, 224, 227);
    public Color Primary => Dark ? Color.FromArgb(240, 240, 242) : Color.FromArgb(28, 28, 30);
    public Color Secondary => Dark ? Color.FromArgb(172, 172, 178) : Color.FromArgb(92, 92, 98);
    public Color Tertiary => Dark ? Color.FromArgb(142, 142, 148) : Color.FromArgb(112, 112, 118);
    public Color Track => Dark ? Color.FromArgb(64, 64, 67) : Color.FromArgb(224, 224, 228);
    public Color Hover => Dark ? Color.FromArgb(50, 50, 53) : Color.FromArgb(237, 237, 240);

    public static readonly Color Blue = Color.FromArgb(0, 122, 255), Orange = Color.FromArgb(255, 149, 0), Red = Color.FromArgb(255, 69, 58), Green = Color.FromArgb(48, 190, 90),
        Purple = Color.FromArgb(175, 82, 222), Gray = Color.FromArgb(142, 142, 147);

    public static Color Tint(double used) => used >= 95 ? Red : used >= 80 ? Orange : Blue;
    public static Color Of(TagKind kind) => kind switch { TagKind.Ending => Purple, TagKind.Idle => Green, TagKind.High => Orange, _ => Gray };
    /// 小字用的颜色：向正文颜色靠拢，两种背景上都看得清
    public Color Readable(Color color) => Mix(color, Primary, 0.38);
    public static Color Mix(Color a, Color b, double share) => Color.FromArgb((int)(a.R + (b.R - a.R) * share), (int)(a.G + (b.G - a.G) * share), (int)(a.B + (b.B - a.B) * share));
}
