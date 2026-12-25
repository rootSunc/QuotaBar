namespace QuotaKite;

/// Kimi Code。优先用官方 CLI 的登录，其次用 OpenCode 里保存的 Kimi Code 密钥。
public sealed class KimiSource : Source
{
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(15);

    private static JsonObject? Login() => Files.ReadJson(Paths.InHome(".kimi-code", "credentials", "kimi-code.json"));

    public override IEnumerable<Account> Discover(Settings settings) => Detected().Concat(KeyStore.Accounts(Provider.Kimi, settings));
    private static IEnumerable<Account> Detected()
    {
        if (Str(Login()?["access_token"]) is { } token)
        {
            var claims = JwtClaims(token);
            return [Default(Provider.Kimi, Str(claims?["user_id"]) ?? Str(claims?["sub"]) ?? "default")];
        }
        return OpenCode.Key(["kimi-for-coding"]) == null ? [] : [new(Provider.Kimi, "opencode", "OpenCode", null, true)];
    }

    public override FetchResult Remote(Account account)
    {
        string? token;
        if (KeyStore.Owns(account)) token = KeyStore.Read(account);
        else if (account.Id == "opencode") token = OpenCode.Key(["kimi-for-coding"]);
        else
        {
            var login = Login();
            token = Str(login?["access_token"]);
            // token 约 15 分钟过期。refresh token 只能用一次，替 CLI 续期会让它掉线
            if (token != null && EpochDate(Num(login!["expires_at"])) <= DateTimeOffset.UtcNow) return Failure.Renew("Kimi Code");
        }
        if (token == null) return Failure.SignedOut;
        var response = Http.Send("https://api.kimi.com/coding/v1/usages", Http.Bearer(token));
        return response.Status != 200 ? Http.Problem(response) : FetchResult.Of(ParseUsage(Parse(response.Body), DateTimeOffset.UtcNow));
    }

    /// 新格式给比例（usages），旧格式给次数（limits 为 5 小时，usage 为每周）
    public static Reading? ParseUsage(JsonObject? root, DateTimeOffset at)
    {
        Window? Read(Kind kind, string pool, JsonObject? count)
        {
            if (Obj(Obj(root?["usages"])?[pool]) is { } item && Num(item["used_ratio"]) is >= 0 and var ratio) return new(kind, ratio * 100, IsoDate(item["reset_time"]));
            if (Num(count?["limit"]) is not (> 0 and var limit) || (Num(count!["used"]) ?? limit - Num(count["remaining"])) is not { } used) return null;
            return new(kind, used / limit * 100, new[] { "resetTime", "resetAt", "reset_time", "reset_at" }.Select(name => IsoDate(count[name])).FirstOrDefault(date => date != null));
        }
        var rate = List(root?["limits"]).FirstOrDefault(item => Obj(item["window"]) is { } window && Num(window["duration"]) == 300 && Str(window["timeUnit"])?.EndsWith("MINUTE", StringComparison.Ordinal) == true);
        return Reading.From([Read(Kind.FiveHour, "limit_5h", Obj(rate?["detail"])), Read(Kind.Weekly, "limit_7d", Obj(root?["usage"])), Read(Kind.Monthly, "limit_month_total", null)], at);
    }
}
