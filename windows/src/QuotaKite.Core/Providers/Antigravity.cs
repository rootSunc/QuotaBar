namespace QuotaKite;

/// 通过官方 `agy usage` 查询。多账户靠各自独立的用户目录隔离。
public sealed class AntigravitySource : Source
{
    public override IEnumerable<string> Watched => Homes(Provider.Antigravity).Select(home => Path.Combine(home ?? Paths.Home, ".gemini", "antigravity-cli", "conversations"));
    public override TimeSpan? EventGap => TimeSpan.FromMinutes(2);
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(30);
    public override bool WritesWhenQueried => true;

    public static Dictionary<string, string> Environment(string? home)
    {
        var env = new Dictionary<string, string> { ["AGY_CLI_DISABLE_AUTO_UPDATE"] = "true" };
        if (home != null) { env["USERPROFILE"] = env["HOME"] = home; env["AGY_CLI_FORCE_FILE_TOKEN_STORAGE"] = "true"; }
        return env;
    }

    public override IEnumerable<Account> Discover(Settings settings)
    {
        if (Tool.Find("agy") == null) return [];
        // agy 不提供账户信息，只能以目录作为标识
        return Homes(Provider.Antigravity).Where(home => Directory.Exists(Path.Combine(home ?? Paths.Home, ".gemini", "antigravity-cli"))).Select(home =>
            home == null ? Default(Provider.Antigravity) : new Account(Provider.Antigravity, Path.GetFileName(home), L("Account ", "账户 ") + Path.GetFileName(home), home, false));
    }

    public override FetchResult Remote(Account account)
    {
        if (Tool.Find("agy") is not { } agy) return Failure.MissingTool("agy");
        var result = Tool.Run(agy, ["usage", "--output-format", "json"], TimeSpan.FromSeconds(30), Environment(account.Home));
        return result?.Status != 0 ? Failure.QueryFailed : FetchResult.Of(ParseUsage(Parse(result.Output), DateTimeOffset.UtcNow));
    }

    public static Reading? ParseUsage(JsonObject? root, DateTimeOffset at) => Reading.From(List(Obj(Obj(root?["command"])?["data"])?["groups"]).SelectMany(group =>
    {
        var name = Str(group["name"])?.StartsWith("Gemini", StringComparison.Ordinal) == true ? "Gemini" : "Claude/GPT";
        return List(group["buckets"]).Select(bucket => Num(bucket["remaining_fraction"]) is { } left
            ? new Window(Str(bucket["window"]) == "5h" ? Kind.FiveHour : Kind.Weekly, (1 - left) * 100, IsoDate(bucket["reset_time"]), name) : null);
    }), at);
}
