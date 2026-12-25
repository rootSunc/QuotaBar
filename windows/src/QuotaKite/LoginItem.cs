using Microsoft.Win32;

namespace QuotaKite;

/// Register startup in the current user's Run key.
internal static class LoginItem
{
    private const string Run = @"Software\Microsoft\Windows\CurrentVersion\Run", Name = "QuotaKite";
    private static string Command => $"\"{Environment.ProcessPath}\"";

    /// Register only installed builds.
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
