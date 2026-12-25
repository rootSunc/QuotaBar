namespace QuotaKite;

/// Grok Build CLI。先用它保存的登录查询额度；登录过期时运行官方 `grok usage`，由 CLI 自己续期。
public sealed class GrokSource : Source
{
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(15);

    private static JsonObject? Login() => Login(Files.ReadJson(Paths.InHome(".grok", "auth.json")));

    /// 文件以登录方式为键；新的 OIDC 登录优先于旧的会话登录
    public static JsonObject? Login(JsonObject? file) => (file ?? []).OrderBy(entry => entry.Key.StartsWith("https://auth.x.ai", StringComparison.Ordinal) ? 0 : 1).ThenBy(entry => entry.Key, StringComparer.Ordinal)
        .Select(entry => Obj(entry.Value)).FirstOrDefault(login => Str(login?["key"]) is { Length: > 0 });

    public override IEnumerable<Account> Discover(Settings settings)
    {
        if (Login() is not { } login) return [];
        var email = Str(login["email"]) ?? "";
        return [new(Provider.Grok, Str(login["user_id"]) ?? (email == "" ? "default" : email), email, null, true)];
    }

    public override FetchResult Remote(Account account)
    {
        var login = Login();
        if (Str(login?["key"]) is not { } token) return Failure.SignedOut;
        var now = DateTimeOffset.UtcNow;
        if (IsoDate(login!["expires_at"]) is not { } expires || expires > now)
        {
            var response = Http.Send("https://cli-chat-proxy.grok.com/v1/billing?format=credits", new(Http.Bearer(token)) { ["x-xai-token-auth"] = "xai-grok-cli" });
            if (response.Status == 200 && ParseBilling(Parse(response.Body), now) is { } billing) return FetchResult.Of(billing);
            if (response.Status is not (200 or 401 or 403)) return Http.Problem(response);
        }
        var result = Tool.Find("grok") is { } grok ? Tool.Run(grok, ["usage", "--json"], TimeSpan.FromSeconds(15)) : null;
        return FetchResult.Of(result?.Status == 0 ? ParseCommand(Parse(result.Output), now) : null, Failure.Renew("Grok"));
    }

    public static Reading? ParseBilling(JsonObject? root, DateTimeOffset at)
    {
        if (Obj(root?["config"]) is not { } config) return null;
        var period = Obj(config["currentPeriod"]);
        DateTimeOffset? start = IsoDate(period?["start"]) ?? IsoDate(config["billingPeriodStart"]), end = IsoDate(period?["end"]) ?? IsoDate(config["billingPeriodEnd"]);
        var used = Num(config["creditUsagePercent"]);
        if (used == null && Num(Obj(config["onDemandCap"])?["val"]) is > 0 and var cap) used = Num(Obj(config["onDemandUsed"])?["val"]) / cap * 100;
        // 只有周期、没有百分比时用量未知，不能当作 0%
        return used == null ? null : Reading.From([new Window(WindowKind((end - start)?.TotalSeconds ?? 0), used, end)], at);
    }

    public static Reading? ParseCommand(JsonObject? root, DateTimeOffset at)
    {
        if (Str(root?["status"]) != "ok" || Num(root!["usedPercent"]) is not { } used || root["partialFailure"] != null) return null;
        var kind = Str(root["period"]) switch { "weekly" => Kind.Weekly, "monthly" => Kind.Monthly, _ => Kind.Other };
        return Reading.From([new Window(kind, used, IsoDate(root["resetsAt"]))], at, Str(root["plan"]));
    }
}
