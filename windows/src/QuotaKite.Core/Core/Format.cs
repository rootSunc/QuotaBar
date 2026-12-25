namespace QuotaKite;

public static class Format
{
    public static int Round(double value) => (int)Math.Round(value, MidpointRounding.AwayFromZero);

    public static string Countdown(DateTimeOffset date, DateTimeOffset now)
    {
        var minutes = (int)(date - now).TotalMinutes;
        if (minutes <= 0) return L("Reset", "已重置");
        if (minutes >= 1440) return L($"{minutes / 1440}d {minutes % 1440 / 60}h", $"{minutes / 1440} 天 {minutes % 1440 / 60} 时");
        return minutes >= 60 ? L($"{minutes / 60}h {minutes % 60}m", $"{minutes / 60} 时 {minutes % 60} 分") : L($"{minutes}m", $"{minutes} 分");
    }

    public static string Ago(DateTimeOffset date, DateTimeOffset now)
    {
        var minutes = (int)(now - date).TotalMinutes;
        if (minutes < 1) return L("just now", "刚刚");
        return minutes < 60 ? L($"{minutes}m ago", $"{minutes} 分钟前") : minutes < 1440 ? L($"{minutes / 60}h ago", $"{minutes / 60} 小时前") : L($"{minutes / 1440}d ago", $"{minutes / 1440} 天前");
    }

    /// 三位以内的约数：950、12K、7.0M、1.7B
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

    public static string ResetText(Window window, DateTimeOffset now) =>
        window.IsExpired(now) ? L("Reset", "已重置") : window.IsNotStarted(now) ? L("Not started", "未开始") : window.ResetsAt is { } reset ? Countdown(reset, now) : "—";
}
