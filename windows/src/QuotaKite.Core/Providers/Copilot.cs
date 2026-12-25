namespace QuotaKite;

/// `gh` 自带多用户，逐个取 token 查询。
public sealed class CopilotSource : Source
{
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(30);

    public override IEnumerable<Account> Discover(Settings settings)
    {
        var (users, active) = ParseHosts(System.Text.Encoding.UTF8.GetString(Files.Read(Path.Combine(Paths.Roaming, "GitHub CLI", "hosts.yml"))));
        return users.Select(user => new Account(Provider.Copilot, user, user, null, user == active));
    }

    /// 只取 github.com 下的用户名
    public static (List<string> Users, string? Active) ParseHosts(string text)
    {
        bool inHost = false;
        int? usersIndent = null, userIndent = null;
        var users = new List<string>();
        string? active = null;
        foreach (var line in text.Split('\n').Select(line => line.TrimEnd('\r')))
        {
            var body = line.TrimStart(' ');
            var indent = line.Length - body.Length;
            if (body == "" || body.StartsWith('#')) continue;
            if (indent == 0) { inHost = body == "github.com:"; usersIndent = null; continue; }
            if (!inHost) continue;
            if (indent > usersIndent)
            {
                userIndent ??= indent;
                if (indent == userIndent && body.IndexOf(':') is >= 0 and var colon) users.Add(body[..colon]);
                continue;
            }
            usersIndent = null;
            if (body == "users:") { usersIndent = indent; userIndent = null; }
            else if (body.StartsWith("user: ", StringComparison.Ordinal)) active = body[6..];
        }
        if (active != null && !users.Contains(active)) users.Insert(0, active);
        return (users, active);
    }

    public override FetchResult Remote(Account account)
    {
        if (Tool.Find("gh") is not { } gh) return Failure.MissingTool("gh");
        var token = Tool.Run(gh, ["auth", "token", "--hostname", "github.com", "--user", account.Id], TimeSpan.FromSeconds(15));
        if (token?.Status != 0 || token.Text.Trim() is not { Length: > 0 } secret) return Failure.SignedOut;
        var response = Http.Send("https://api.github.com/copilot_internal/user", Http.Bearer(secret));
        if (response.Status == 404) return new(null, Failure.NoCopilot, TimeSpan.FromDays(1));
        return response.Status != 200 ? Http.Problem(response) : FetchResult.Of(ParseUsage(Parse(response.Body), DateTimeOffset.UtcNow));
    }

    public static Reading? ParseUsage(JsonObject? root, DateTimeOffset at)
    {
        if (Obj(Obj(root?["quota_snapshots"])?["premium_interactions"]) is not { } premium) return null;
        var reset = IsoDate(root!["quota_reset_date_utc"]);
        var window = Is(premium["unlimited"], true) ? new Window(Kind.Monthly, null, reset, Credits: Num(premium["credits_used"]))
            : Num(premium["percent_remaining"]) is { } left ? new Window(Kind.Monthly, 100 - left, reset) : null;
        return Reading.From([window], at, Capitalized(Str(root["copilot_plan"])));
    }
}
