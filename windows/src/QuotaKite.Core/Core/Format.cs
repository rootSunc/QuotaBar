namespace QuotaKite;

public static class Format
{
    public static int Round(double value) => (int)Math.Round(value, MidpointRounding.AwayFromZero);

    public static string Countdown(DateTimeOffset date, DateTimeOffset now, bool detailed = false)
    {
        if (date <= now) return L("Reset", "已重置");
        var remaining = date - now;
        if (remaining.TotalSeconds < 60) return L("<1m", "<1 分");
        var minutes = (int)Math.Ceiling(remaining.TotalMinutes);
        if (minutes >= 1440)
        {
            var period = L($"{minutes / 1440}d {minutes % 1440 / 60}h", $"{minutes / 1440} 天 {minutes % 1440 / 60} 时");
            return detailed ? period + L($" {minutes % 60}m", $" {minutes % 60} 分") : period;
        }
        return minutes >= 60 ? L($"{minutes / 60}h {minutes % 60}m", $"{minutes / 60} 时 {minutes % 60} 分") : L($"{minutes}m", $"{minutes} 分");
    }

    public static string Ago(DateTimeOffset date, DateTimeOffset now)
    {
        var minutes = (int)(now - date).TotalMinutes;
        if (minutes < 1) return L("just now", "刚刚");
        return minutes < 60 ? L($"{minutes}m ago", $"{minutes} 分钟前") : minutes < 1440 ? L($"{minutes / 60}h ago", $"{minutes / 60} 小时前") : L($"{minutes / 1440}d ago", $"{minutes / 1440} 天前");
    }

    /// Compact counts for the panel, e.g. 950, 12K or 7.0M.
    public static string Short(long count)
    {
        if (count < 1000) return count.ToString();
        double value = count;
        foreach (var unit in "KMB")
        {
            value /= 1000;
            if (value < 9.95) return value.ToString("0.0", System.Globalization.CultureInfo.InvariantCulture) + unit;
            if (value < 999.5 || unit == 'B') return Round(value) + unit.ToString();
        }
        return "";
    }

    public static string CompactLabel(Window window) => (window.Group, window.Kind) switch
    {
        (string group, Kind.FiveHour) => group + L(" 5h", " 5时"),
        (string group, Kind.Weekly) => group + L(" 7d", " 每周"),
        _ => window.Label
    };

    public static string ResetText(Window window, DateTimeOffset now) =>
        window.IsExpired(now) ? L("Refresh due", "待刷新") : window.IsNotStarted(now) ? L("Not started", "未开始") : window.ResetsAt is { } reset ? Countdown(reset, now) : "—";

    public static string? ResetTime(Window window, DateTimeOffset now, bool full = false)
    {
        if (window.ResetsAt is not { } date || window.Used == null || date <= now || window.IsNotStarted(now)) return null;
        return date.ToLocalTime().ToString(full ? "yyyy-MM-dd HH:mm:ss" : "M/d HH:mm", System.Globalization.CultureInfo.InvariantCulture);
    }

    public static string? ResetDetail(Window window, DateTimeOffset now)
    {
        if (window.ResetsAt is not { } date || ResetTime(window, now, full: true) is not { } time) return null;
        var left = Countdown(date, now, detailed: true);
        return L($"{window.Label} · Resets at {time} ({left} left)", $"{window.Label} · {time} 重置（剩余 {left}）");
    }
}
