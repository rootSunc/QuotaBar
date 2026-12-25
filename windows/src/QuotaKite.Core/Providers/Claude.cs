namespace QuotaKite;

/// Prefer readings from the Claude Code plugin and fall back to the official CLI cache.
public sealed class ClaudeSource : Source
{
    public override IEnumerable<string> Watched => [Paths.ClaudeLive];
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(30);

    private static JsonObject? Config(string? home) => Files.ReadJson(Path.Combine(home ?? Paths.Home, ".claude.json"));

    public override IEnumerable<Account> Discover(Settings settings) => Homes(Provider.Claude).Select(home =>
    {
        var login = Obj(Config(home)?["oauthAccount"]);
        return Str(login?["accountUuid"]) is { } user ? new Account(Provider.Claude, user + "_" + Str(login!["organizationUuid"]), Str(login["emailAddress"]) ?? "", home, home == null) : null;
    }).OfType<Account>();

    public override Reading? Local(Account account, Settings settings, IReadOnlySet<string>? changed)
    {
        var config = Config(account.Home);
        var cached = ParseCache(config, account.Id);
        var path = Path.Combine(Paths.ClaudeLive, account.Id + ".json");
        var live = Files.Modified(path) is { } modified ? ParseLive(Files.Read(path), modified) : null;
        if (live != null) live = live with { Plan = Plan(config) };
        return live == null || cached?.At > live.At ? cached : live;
    }

    public override FetchResult Remote(Account account)
    {
        if (Tool.Find("claude") is not { } claude) return Failure.MissingTool("claude");
        var started = DateTimeOffset.UtcNow;
        // /usage 不消耗额度，并由 CLI 自己续期登录；不加载用户设置，因此不会触发用户的 hooks 和插件
        var result = Tool.Run(claude, ["-p", "/usage", "--setting-sources", "", "--strict-mcp-config", "--no-session-persistence", "--output-format", "json"],
                              TimeSpan.FromSeconds(30), account.Home == null ? null : new() { ["CLAUDE_CONFIG_DIR"] = account.Home });
        if (result?.Status != 0 || Is(Parse(result.Output)?["is_error"], true)) return Failure.QueryFailed;
        return ParseCache(Config(account.Home), account.Id) is { } reading && reading.At > started.AddMinutes(-1) ? FetchResult.Of(reading) : new(null, Failure.Limited, TimeSpan.FromHours(1));
    }

    private static string? Plan(JsonObject? config) => Capitalized(Str(Obj(config?["oauthAccount"])?["organizationType"])?.Replace("claude_", ""));

    public static Reading? ParseLive(byte[] data, DateTimeOffset at) => Reading.From(List(Parse(data)?["windows"]).Select(item =>
        Num(item["percentUsed"]) is not { } used ? null : Str(item["kind"]) switch
        {
            "five_hour" => new Window(Kind.FiveHour, used, IsoDate(item["resetsAt"])),
            "seven_day" => new Window(Kind.Weekly, used, IsoDate(item["resetsAt"])),
            _ => null,
        }), at);

    public static Reading? ParseCache(JsonObject? config, string accountId)
    {
        var cache = Obj(config?["cachedUsageUtilization"]);
        if (EpochDate(Num(cache?["fetchedAtMs"]) / 1000) is not { } at || Str(cache!["accountUuid"]) is not { } user || !accountId.StartsWith(user, StringComparison.Ordinal)) return null;
        var usage = Obj(cache["utilization"]);
        return Reading.From(new[] { ("five_hour", Kind.FiveHour), ("seven_day", Kind.Weekly) }.Select(x =>
            Obj(usage?[x.Item1]) is { } item && Num(item["utilization"]) is { } used ? new Window(x.Item2, used, IsoDate(item["resets_at"])) : null), at, Plan(config));
    }
}
