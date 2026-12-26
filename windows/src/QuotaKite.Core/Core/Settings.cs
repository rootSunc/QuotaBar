using System.Text.Json;

namespace QuotaKite;

public sealed record SavedLogin(string Id, string Label);
/// 手动填写的 API 密钥。密钥本身在凭据管理器里
public sealed record SavedKey(Provider Provider, string Id, string Label);
public sealed record SeenLogin(string Id, DateTimeOffset Since);

public sealed class Settings
{
    public Dictionary<string, string> Names { get; set; } = [];
    public HashSet<string> Hidden { get; set; } = [];
    /// 用户对“是否参与托盘显示”的选择；没有选过的按是否为当前账户决定
    public Dictionary<string, bool> Tray { get; set; } = [];
    public List<SavedLogin> Cursor { get; set; } = [];
    /// 某个目录里的账户是从什么时候开始使用的，用来排除切换账户之前的日志
    public Dictionary<string, SeenLogin> Seen { get; set; } = [];
    /// 已经默认开启过登录时启动。之后以用户的选择为准
    public bool LoginItemSet { get; set; }
    public Language Language { get; set; } = Language.En;
    public List<SavedKey> Keys { get; set; } = [];
    public bool CountsTokens { get; set; } = true;
    public bool ChecksForUpdates { get; set; } = true;
    public DateTimeOffset? LastUpdateCheck { get; set; }
    public UpdateChecker.Release? LatestRelease { get; set; }

    private static string File => Path.Combine(Paths.Support, "settings.json");
    public static Settings Load() => Files.Load<Settings>(File) ?? new();
    public void Save() => Files.Save(File, this);
    /// Snapshot for background work.
    public Settings Copy() => JsonSerializer.Deserialize<Settings>(JsonSerializer.Serialize(this))!;

    /// Account directories created by QuotaKite.
    public static IEnumerable<string> AddedHomes(Provider provider)
    {
        try { return Directory.GetDirectories(Paths.Accounts(provider)).Order(StringComparer.Ordinal); }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { return []; }
    }
}

/// 上次的读数，启动时先显示。只含百分比、重置时间和套餐名。
public static class Cache
{
    private static string File => Path.Combine(Paths.Support, "cache.json");
    public static Dictionary<string, Reading> Load() => Files.Load<Dictionary<string, Reading>>(File) ?? [];
    public static void Save(Dictionary<string, Reading> readings) => Files.Save(File, readings);
}
