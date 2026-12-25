using Microsoft.Win32;

namespace QuotaBar;

/// 登录 Windows 时启动，写在当前用户的 Run 里
internal static class LoginItem
{
    private const string Run = @"Software\Microsoft\Windows\CurrentVersion\Run", Name = "QuotaBar";
    private static string Command => $"\"{Environment.ProcessPath}\"";

    /// 由安装包装好的才登记，开发时编译出来的不登记
    public static bool IsInstalled => File.Exists(Path.Combine(AppContext.BaseDirectory, "uninstall.exe"));

    public static bool Enabled
    {
        get { using var key = Registry.CurrentUser.OpenSubKey(Run); return key?.GetValue(Name) as string == Command; }
        set
        {
            using var key = Registry.CurrentUser.CreateSubKey(Run);
            if (value) key.SetValue(Name, Command); else key.DeleteValue(Name, throwOnMissingValue: false);
        }
    }
}
