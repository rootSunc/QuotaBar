using System.Security.Cryptography;
using System.Text;

namespace QuotaKite;

/// GLM Coding Plan（Z.ai 和智谱）。它没有自己的 CLI，密钥取自 OpenCode 或 Claude Code 的设置。
public sealed class GLMSource : Source
{
    public sealed record Login(string Key, string Host, string Label);
    private static readonly string[] Hosts = ["api.z.ai", "open.bigmodel.cn"];
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(15);

    private static IEnumerable<Login> Logins() => new[] { "zai-coding-plan", "zhipuai-coding-plan" }.Zip(Hosts)
        .Select(x => OpenCode.Key([x.First]) is { } key ? new Login(key, x.Second, "OpenCode") : null)
        .Append(FromClaude(Files.ReadJson(Paths.InHome(".claude", "settings.json")))).OfType<Login>();

    /// Claude Code 改用 GLM 时，设置里的地址指向 GLM。只认官方域名，密钥不会发到别处
    public static Login? FromClaude(JsonObject? settings)
    {
        var env = Obj(settings?["env"]);
        if (!Uri.TryCreate(Str(env?["ANTHROPIC_BASE_URL"]), UriKind.Absolute, out var url) || url.Scheme != "https" || !Hosts.Contains(url.Host)) return null;
        return (Str(env!["ANTHROPIC_AUTH_TOKEN"]) ?? Str(env["ANTHROPIC_API_KEY"])) is { Length: > 0 } key ? new(key, url.Host, "Claude Code") : null;
    }

    /// 用密钥的摘要区分账户，密钥本身不落盘
    public static string Id(Login login) => Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(login.Key)))[..12];

    public override IEnumerable<Account> Discover(Settings settings) => Logins().DistinctBy(Id).Select((login, index) => new Account(Provider.GLM, Id(login), login.Label, null, index == 0)).Concat(KeyStore.Accounts(Provider.GLM, settings));

    public override FetchResult Remote(Account account)
    {
        // 手动填写的密钥也只发往官方域名
        var found = !KeyStore.Owns(account) ? Logins().FirstOrDefault(login => Id(login) == account.Id)
            : KeyStore.Host(account) is { } host && Hosts.Contains(host) && KeyStore.Read(account) is { } key ? new Login(key, host, "") : null;
        if (found is not { } login) return Failure.SignedOut;
        var response = Http.Send($"https://{login.Host}/api/monitor/usage/quota/limit", Http.Bearer(login.Key));
        if (response.Status != 200) return Http.Problem(response);
        var root = Parse(response.Body);
        // 出错时状态码仍是 200，原因在 code 里
        return FetchResult.Of(ParseUsage(root, DateTimeOffset.UtcNow), Num(root?["code"]) is 401 or (>= 1000 and <= 1003) ? Failure.SignedOut : Is(root?["success"], true) ? Failure.NoPlan : Failure.BadFormat);
    }

    public static Reading? ParseUsage(JsonObject? root, DateTimeOffset at)
    {
        var data = Obj(root?["data"]);
        return Reading.From(List(data?["limits"]).Select(item =>
        {
            if (Num(item["percentage"]) is not { } percent || Num(item["unit"]) is not { } unit || Num(item["number"]) is not { } count) return null;
            var used = Num(item["usage"]) is > 0 and var limit ? Num(item["currentValue"]) / limit * 100 ?? percent : percent;
            var reset = EpochDate(Num(item["nextResetTime"]) / 1000);
            return Str(item["type"]) switch
            {
                "TIME_LIMIT" => new Window(Kind.Monthly, used, reset, "MCP"),
                "TOKENS_LIMIT" or "CREDIT_LIMIT" => new Window(WindowKind(count * unit switch { 1 => 86400, 3 => 3600, 5 => 60, 6 => 7 * 86400, _ => 0 }), used, reset),
                _ => null,
            };
        }), at, Capitalized(Str(data?["planName"]) ?? Str(data?["level"])));
    }
}
