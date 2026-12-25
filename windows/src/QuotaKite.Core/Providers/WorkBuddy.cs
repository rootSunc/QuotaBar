namespace QuotaKite;

/// 腾讯 WorkBuddy 和同系的 CodeBuddy CLI。只读登录文件，从不续期：替它续期会让官方工具掉线。
/// WorkBuddy 5.6 encrypts sign-ins, so only token counts are available. CodeBuddy CLI also provides quota data.
public sealed class WorkBuddySource : Source
{
    private static readonly string[] Hosts = ["www.codebuddy.cn", "www.codebuddy.ai"];
    private static string Shared(string name) => Path.Combine(Paths.Local, "CodeBuddyExtension", "Data", "Public", "auth", name);
    private static string Cli => Shared("Tencent-Cloud.coding-copilot.info");
    private static readonly FetchResult TokensOnly = new(null, Failure.TokensOnly, TimeSpan.FromDays(1));
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(15);

    /// 退出登录后文件还在，旁边会多一个 .logged-out
    private static JsonObject? Login(params string[] paths) => paths.Where(path => !File.Exists(path + ".logged-out")).Select(Files.ReadJson).FirstOrDefault(login => User(login) != null);
    public static string? User(JsonObject? login) => Str(Obj(login?["account"])?["uid"]) is { Length: > 0 } user ? user : null;

    public override IEnumerable<Account> Discover(Settings settings)
    {
        (string Kind, string Label, string[] Paths)[] places =
        [
            ("workbuddy", "WorkBuddy", [Paths.InHome(".workbuddy", "auth", "workbuddy-desktop.info"), Shared("workbuddy-desktop.info")]),
            ("workbuddy-ai", L("WorkBuddy International", "WorkBuddy 国际版"), [Paths.InHome(".workbuddy-ai", "auth", "workbuddy-desktop-ai.info"), Shared("workbuddy-desktop-ai.info")]),
            ("codebuddy", "CodeBuddy", [Cli]),
        ];
        foreach (var (kind, label, paths) in places)
            if (User(Login(paths)) is { } user) yield return new(Provider.WorkBuddy, kind + "_" + user, label, null, true);
    }

    public override FetchResult Remote(Account account)
    {
        if (!account.Id.StartsWith("codebuddy_", StringComparison.Ordinal)) return TokensOnly;
        var login = Login(Cli);
        if (User(login) is not { } user || account.Id != "codebuddy_" + user || Obj(login!["auth"]) is not { } auth) return Failure.SignedOut;
        // 企业版是另一个接口；加密的登录和不认识的域名也不查
        if (Str(Obj(login["account"])?["enterpriseId"]) is { Length: > 0 } || Str(auth["accessToken"]) is not { } token || Str(auth["domain"]) is not { } host || !Hosts.Contains(host)) return TokensOnly;
        if (EpochDate(Num(auth["expiresAt"]) / 1000) <= DateTimeOffset.UtcNow) return Failure.Renew("CodeBuddy");
        var headers = Http.Bearer(token);
        (headers["X-User-Id"], headers["X-Domain"], headers["X-Product"]) = (user, host, "SaaS");
        var response = Http.Send($"https://{host}/billing/meter/get-user-resource-summary", headers, "{}");
        return response.Status != 200 ? Http.Problem(response) : FetchResult.Of(ParseUsage(Parse(response.Body), DateTimeOffset.UtcNow));
    }

    /// 各资源包的 credits 合计。这个接口不含重置时间
    public static Reading? ParseUsage(JsonObject? root, DateTimeOffset at)
    {
        var data = Obj(root?["data"]);
        if (Num(root?["code"]) != 0) return null;
        var packages = List(data?["Packages"]).Select(item => (Total: Num(item["CycleTotalCapacity"]), Used: Num(item["CycleUsedCapacity"]) ?? Num(item["CycleTotalCapacity"]) - Num(item["CycleRemainCapacity"]))).ToList();
        var total = packages.Sum(item => item.Total ?? 0);
        if (total <= 0 || packages.Any(item => item.Used == null)) return null;
        return Reading.From([new(Kind.Other, packages.Sum(item => item.Used!.Value) / total * 100)], at, Str(data!["SubscriptionPackageName"]));
    }
}
