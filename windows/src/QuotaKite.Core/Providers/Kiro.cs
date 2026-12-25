namespace QuotaKite;

/// Kiro。只读 kiro-cli 自己保存的登录，续期由它完成。
public sealed class KiroSource : Source
{
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(30);
    // Windows 上的位置没有官方说明：前者按它的源码推断，后者来自第三方工具
    private static string Database => new[] { Path.Combine(Paths.Local, "kiro-cli", "data.sqlite3"), Paths.InHome(".local", "share", "kiro-cli", "data.sqlite3") }.MaxBy(Files.Modified)!;

    private static JsonObject? Login() => new[] { "kirocli:odic:token", "kirocli:social:token" }
        .Select(key => Parse(SQLite.First(Database, $"SELECT value FROM auth_kv WHERE key = '{key}'"))).FirstOrDefault(login => Str(login?["access_token"]) != null);

    public override IEnumerable<Account> Discover(Settings settings) => Login() == null ? [] : [Default(Provider.Kiro)];

    /// 接口地址由 profile 所在区域决定；不认识的区域不发送
    public static string? Endpoint(string? arn) => arn == null ? "https://codewhisperer.us-east-1.amazonaws.com/" : arn.Split(':').ElementAtOrDefault(3) switch
    {
        "us-east-1" => "https://codewhisperer.us-east-1.amazonaws.com/",
        "eu-central-1" => "https://q.eu-central-1.amazonaws.com/",
        _ => null,
    };

    public override FetchResult Remote(Account account)
    {
        var login = Login();
        if (Str(login?["access_token"]) is not { } token) return Failure.SignedOut;
        if (IsoDate(login!["expires_at"]) <= DateTimeOffset.UtcNow) return Failure.Renew("kiro-cli");
        var arn = Str(Parse(SQLite.First(Database, "SELECT value FROM state WHERE key = 'api.codewhisperer.profile'"))?["arn"]);
        if (Endpoint(arn) is not { } url) return Failure.BadFormat;
        var headers = new Dictionary<string, string> { ["Authorization"] = "Bearer " + token, ["X-Amz-Target"] = "AmazonCodeWhispererService.GetUsageLimits" };
        var response = Http.Send(url, headers, (arn == null ? new JsonObject() : new JsonObject { ["profileArn"] = arn }).ToJsonString(), "application/x-amz-json-1.0");
        return response.Status != 200 ? Http.Problem(response) : FetchResult.Of(ParseUsage(Parse(response.Body), DateTimeOffset.UtcNow));
    }

    public static Reading? ParseUsage(JsonObject? root, DateTimeOffset at)
    {
        static double? Value(JsonObject item, string name) => Num(item[name + "WithPrecision"]) ?? Num(item[name]);
        var credit = List(root?["usageBreakdownList"]).FirstOrDefault(item => Str(item["resourceType"]) == "CREDIT");
        if (credit == null || Value(credit, "currentUsage") is not { } total || Value(credit, "usageLimit") is not { } limit) return null;
        // 总用量里含超额部分和赠送额度，分别减去和计入上限
        var used = total - (Value(credit, "currentOverages") ?? 0);
        var capacity = limit + List(credit["bonuses"]).Sum(bonus => Value(bonus, "usageLimit") ?? 0);
        if (capacity <= 0) return null;
        return Reading.From([new Window(Kind.Monthly, Math.Clamp(used / capacity * 100, 0, 100), EpochDate(Num(credit["nextDateReset"] ?? root!["nextDateReset"])))], at,
            Capitalized(Str(Obj(root!["subscriptionInfo"])?["subscriptionTitle"])?.Replace("KIRO ", "")));
    }
}
