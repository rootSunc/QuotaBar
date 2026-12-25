using System.Text.Json.Serialization;

namespace QuotaKite;

[JsonConverter(typeof(JsonStringEnumConverter<Provider>))]
public enum Provider { Claude, Codex, Cursor, Antigravity, Copilot, Windsurf, Kiro, Amp, Grok, Kimi, WorkBuddy, GLM, OpenCodeGo }

public static class ProviderInfo
{
    public static readonly Provider[] All = Enum.GetValues<Provider>();
    public static string Name(this Provider provider) => provider switch
    {
        Provider.Cursor => "Grok / Cursor",
        Provider.Grok => "Grok CLI",
        Provider.Kimi => "Kimi Code",
        Provider.OpenCodeGo => "OpenCode Go",
        _ => provider.ToString(),
    };
    /// Whether QuotaKite can add accounts beyond the current sign-in.
    public static bool CanAddAccounts(this Provider provider) => provider <= Provider.Copilot;
}

[JsonConverter(typeof(JsonStringEnumConverter<Kind>))]
public enum Kind { FiveHour, Daily, Weekly, Monthly, Other }

public static class WindowKinds
{
    /// 窗口名按时长判断，不按服务端的 primary / secondary 判断
    public static Kind WindowKind(double seconds) =>
        seconds <= 0 ? Kind.Other : seconds <= 6 * 3600 ? Kind.FiveHour : seconds <= 36 * 3600 ? Kind.Daily : seconds <= 8 * 86400 ? Kind.Weekly : Kind.Monthly;
}

/// 一个额度窗口。Used 为已用百分比，null 表示不限量或没有百分比；Group 是同一账户有多组额度时的组名；Credits 是不限量时已用的 credits。
public sealed record Window(Kind Kind, double? Used, DateTimeOffset? ResetsAt = null, string? Group = null, double? Credits = null)
{
    [JsonIgnore]
    public string Label
    {
        get
        {
            var name = Kind switch
            {
                Kind.FiveHour => L("5-hour", "5 小时"),
                Kind.Daily => L("Daily", "每天"),
                Kind.Weekly => L("Weekly", "每周"),
                Kind.Monthly => L("Monthly", "每月"),
                _ => L("Quota", "额度"),
            };
            return Group == null ? name : Group + " " + name;
        }
    }
    [JsonIgnore]
    public string UnlimitedText => L("Unlimited", "不限量") + (Credits is { } used ? L($" · {(int)used} credits used", $" · 已用 {(int)used} credits") : "");

    public bool IsExpired(DateTimeOffset now) => ResetsAt <= now;
    /// 现在的已用百分比：过了重置时间就是 0
    public double? Current(DateTimeOffset now) => Used is { } used ? IsExpired(now) ? 0 : used : null;
    /// 显示为 0%：还没用过，或已重置
    public bool IsIdle(DateTimeOffset now) => Current(now) is { } used && Format.Round(used) <= 0;
    public bool IsHigh(DateTimeOffset now) => Current(now) >= 80;
    /// 快到重置时间而额度还有剩：5 小时窗口剩 1 小时，每天剩 4 小时，每周剩 1 天，每月剩 3 天
    public bool IsEnding(DateTimeOffset now) => ResetsAt is { } reset && Current(now) < 99.5 && !IsExpired(now)
        && (reset - now).TotalHours <= Kind switch { Kind.FiveHour => 1, Kind.Daily => 4, Kind.Weekly => 24, _ => 72 };
    /// 滚动窗口用过一次才开始计时；没开始时重置时间一直停在整个窗口之后
    public bool IsNotStarted(DateTimeOffset now) => IsIdle(now) && !IsExpired(now) && (ResetsAt is not { } reset || (reset - now).TotalHours >= 0.98 * Kind switch
    {
        Kind.FiveHour => 5, Kind.Daily => 24, Kind.Weekly => 7 * 24, _ => 30 * 24,
    });
}

/// 一次登录。Home 是登录所在的目录；null 表示 CLI 的默认位置。
public sealed record Account(Provider Provider, string Id, string Label, string? Home, bool IsCurrent)
{
    public string Key => Provider + ":" + Id;
}

public sealed record Reading(Window[] Windows, DateTimeOffset At, string? Plan = null)
{
    public bool Equals(Reading? other) => other != null && At == other.At && Plan == other.Plan && Windows.SequenceEqual(other.Windows);
    public override int GetHashCode() => At.GetHashCode();
    /// 没有任何窗口就不算读到了数据
    public static Reading? From(IEnumerable<Window?> windows, DateTimeOffset at, string? plan = null)
    {
        var list = windows.OfType<Window>().ToArray();
        return list.Length == 0 ? null : new Reading(list, at, plan);
    }
}

/// 查询结果：Reading 和 Error 恰有一个不为空
public sealed record FetchResult(Reading? Reading, Failure? Error, TimeSpan? RetryAfter = null)
{
    public static implicit operator FetchResult(Failure error) => new(null, error);
    /// 读到了就返回读数，否则按格式变化处理
    public static FetchResult Of(Reading? reading, Failure? otherwise = null) => reading != null ? new(reading, null) : new(null, otherwise ?? Failure.BadFormat);
}

/// 界面上的一个账户。IsStale 表示数据已旧到可能不准
public sealed record Row(Account Account, string Name, bool InTray, Reading? Reading, Failure? Error = null, bool IsStale = false)
{
    public IEnumerable<Window> Windows => Reading?.Windows ?? [];
}
