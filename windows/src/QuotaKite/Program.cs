using System.Runtime.InteropServices;

namespace QuotaKite;

internal static class Program
{
    public static string Version { get; } = typeof(Program).Assembly.GetName().Version!.ToString(3);

    [STAThread]
    private static int Main(string[] arguments)
    {
        Text.Current = Settings.Load().Language;
        if (arguments.Contains("--once")) return Debug.Once();
        ApplicationConfiguration.Initialize();
        Application.SetColorMode(SystemColorMode.System);
        if (Array.IndexOf(arguments, "--png") is >= 0 and var index && index + 1 < arguments.Length) return Debug.Render(arguments[index + 1], arguments.Contains("--zh"));

        using var single = new Mutex(true, @"Local\QuotaKite", out var isFirst);
        if (!isFirst) return 0;   // Another instance is running.
        using var app = new TrayApp(openPanel: arguments.Contains("--open-panel"), openTokens: arguments.Contains("--open-tokens"));
        Application.Run(app);
        return 0;
    }
}

internal static class Native
{
    [DllImport("user32")] public static extern bool DestroyIcon(nint icon);
    [DllImport("user32")] public static extern bool SetForegroundWindow(nint window);
    [DllImport("dwmapi")] public static extern int DwmSetWindowAttribute(nint window, int attribute, ref int value, int size);
    [DllImport("kernel32")] public static extern bool AttachConsole(int process);
}
