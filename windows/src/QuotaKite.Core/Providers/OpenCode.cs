namespace QuotaKite;

/// OpenCode 保存的登录。新版在数据库里，旧版在 auth.json。它在 Windows 上也用 ~/.local/share。
public static class OpenCode
{
    /// 按给出的顺序找第一个可用的密钥。legacy 是旧版 auth.json 里可接受的名称，默认相同
    public static string? Key(string[] names, string[]? legacy = null)
    {
        var folder = Paths.InHome(".local", "share", "opencode");
        // 有新表时以它为准：旧文件里可能还留着已退出的登录。旧版 Windows 自带的 SQLite 没有 JSON 函数，所以自己拼接
        var rows = SQLite.Values(Path.Combine(folder, "opencode.db"), $"SELECT CAST(integration_id || char(10) || value AS BLOB) FROM credential WHERE active = 1 AND integration_id IN ({string.Join(",", names.Select(name => $"'{name}'"))})");
        if (rows != null)
        {
            var found = rows.Select(row => row.Split('\n', 2)).Where(parts => parts.Length == 2).ToLookup(parts => parts[0], parts => Parse(parts[1]));
            return names.Select(name => Secret(found[name].FirstOrDefault(), DateTimeOffset.UtcNow)).FirstOrDefault(key => key != null);
        }
        var file = Files.ReadJson(Path.Combine(folder, "auth.json"));
        return (legacy ?? names).Select(name => Secret(Obj(file?[name]), DateTimeOffset.UtcNow)).FirstOrDefault(key => key != null);
    }

    public static string? Secret(JsonObject? entry, DateTimeOffset now) => Str(entry?["type"]) switch
    {
        "api" or "key" => Str(entry!["key"]),
        "oauth" => EpochDate(Num(entry!["expires"]) / 1000) > now ? Str(entry["access"]) : null,
        _ => null,
    };
}

/// OpenCode Go 订阅
public sealed class OpenCodeGoSource : Source
{
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(15);

    private static string? Key() => OpenCode.Key(["opencode-go", "opencode"], legacy: ["opencode-go"]);

    public override IEnumerable<Account> Discover(Settings settings) => (Key() == null ? [] : new[] { Default(Provider.OpenCodeGo) }).Concat(KeyStore.Accounts(Provider.OpenCodeGo, settings));

    public override FetchResult Remote(Account account)
    {
        if ((KeyStore.Owns(account) ? KeyStore.Read(account) : Key()) is not { } key) return Failure.SignedOut;
        var response = Http.Send("https://opencode.ai/zen/go/v1/usage", Http.Bearer(key));
        return response.Status != 200 ? Http.Problem(response) : FetchResult.Of(ParseUsage(Parse(response.Body), DateTimeOffset.UtcNow));
    }

    public static Reading? ParseUsage(JsonObject? root, DateTimeOffset at)
    {
        var usage = Obj(root?["usage"]);
        return Reading.From(new[] { ("rolling", Kind.FiveHour), ("weekly", Kind.Weekly), ("monthly", Kind.Monthly) }.Select(x =>
            Obj(usage?[x.Item1]) is { } item && Num(item["percent"]) is { } used ? new Window(x.Item2, used, IsoDate(item["resetsAt"])) : null), at);
    }
}
