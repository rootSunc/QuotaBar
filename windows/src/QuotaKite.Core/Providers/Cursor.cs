using System.Collections.Concurrent;

namespace QuotaKite;

/// Keep additional accounts in Credential Manager alongside the CLI and app sign-ins.
public sealed class CursorSource : Source
{
    public override IEnumerable<string> Watched => [Paths.InHome(".cursor")];
    public override TimeSpan? EventGap => TimeSpan.FromMinutes(1);
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(15);

    private readonly ConcurrentDictionary<string, string> tokens = new();   // In memory only

    private sealed record Login(string Id, string Token, string Email);

    private static Login? Make(string? token, Func<string?> email) => Str(JwtClaims(token)?["sub"]) is { } id ? new(id, token!, email() ?? "") : null;

    private static Login? Cli() => Make(Str(Files.ReadJson(Path.Combine(Paths.Roaming, "Cursor", "auth.json"))?["accessToken"]),
        () => Str(Obj(Files.ReadJson(Paths.InHome(".cursor", "cli-config.json"))?["authInfo"])?["email"]));

    private static Login? App()
    {
        string? Value(string key) => SQLite.First(Path.Combine(Paths.Roaming, "Cursor", "User", "globalStorage", "state.vscdb"), $"SELECT value FROM ItemTable WHERE key = 'cursorAuth/{key}'")?.Trim('"');
        return Make(Value("accessToken"), () => Value("cachedEmail"));
    }

    public static bool HasCliLogin => Cli() != null;
    private static string Target(string id) => Paths.StorageName + "/cursor/" + id;

    /// 保存 CLI 当前的登录，返回账户
    public static SavedLogin? SaveCurrent() => Cli() is { } login && Credentials.Save(Target(login.Id), login.Token) ? new(login.Id, login.Email) : null;
    public static void DeleteSaved(string id) => Credentials.Delete(Target(id));

    public override IEnumerable<Account> Discover(Settings settings)
    {
        var current = new[] { Cli(), App() }.OfType<Login>().DistinctBy(login => login.Id).ToList();
        foreach (var login in current) tokens[login.Id] = login.Token;
        var found = current.Select(login => new Account(Provider.Cursor, login.Id, login.Email, null, true)).ToList();
        foreach (var saved in settings.Cursor.Where(saved => current.All(login => login.Id != saved.Id)))
        {
            if (Credentials.Read(Target(saved.Id)) is { } token) tokens[saved.Id] = token; else tokens.TryRemove(saved.Id, out _);
            found.Add(new(Provider.Cursor, saved.Id, saved.Label, null, false));
        }
        return found;
    }

    private static Dictionary<string, string> Headers(string id, string token) => new() { ["Cookie"] = $"WorkosCursorSessionToken={Uri.EscapeDataString(id)}%3A%3A{token}", ["Origin"] = "https://cursor.com" };

    /// Daily token usage of the current account since `since`; null when signed out or the query fails
    public static Dictionary<string, Tokens>? Usage(DateTimeOffset since)
    {
        if ((Cli() ?? App()) is not { } login) return null;
        var days = new Dictionary<string, Tokens>();
        var read = 0;
        for (var page = 1; page <= 50; page++)   // 1000 events per page; the limit is only a safeguard
        {
            var body = $$"""{"teamId":0,"startDate":"{{since.ToUnixTimeMilliseconds()}}","endDate":"{{DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()}}","page":{{page}},"pageSize":1000}""";
            var response = Http.Send("https://cursor.com/api/dashboard/get-filtered-usage-events", Headers(login.Id, login.Token), body);
            if (response.Status != 200 || Parse(response.Body) is not { } root) return null;
            var count = AddUsage(root, days);
            read += count;
            if (count == 0 || !(read < Num(root["totalUsageEventsCount"]))) break;
        }
        return days;
    }

    /// Adds one page of events to the daily usage and returns the number of events
    public static int AddUsage(JsonObject root, Dictionary<string, Tokens> days)
    {
        var events = List(root["usageEventsDisplay"]).ToList();
        foreach (var item in events)
        {
            if (EpochDate(Num(item["timestamp"]) / 1000) is not { } at || Obj(item["tokenUsage"]) is not { } usage) continue;
            long Count(string name) => (long)Math.Clamp(Num(usage[name]) ?? 0, 0, 1e15);
            var day = TokenStats.Day(at.ToLocalTime().Date);
            days[day] = days.GetValueOrDefault(day) + new Tokens(Count("inputTokens") + Count("cacheWriteTokens") + Count("outputTokens"), Count("cacheReadTokens"));
        }
        return events.Count;
    }

    public override FetchResult Remote(Account account)
    {
        if (!tokens.TryGetValue(account.Id, out var token)) return Failure.SignedOut;
        var headers = Headers(account.Id, token);
        var period = Http.Send("https://cursor.com/api/dashboard/get-current-period-usage", headers, "{}");
        if (period.Status != 200) return Http.Problem(period);
        var summary = Http.Send("https://cursor.com/api/usage-summary", headers);
        return summary.Status != 200 ? Http.Problem(summary) : FetchResult.Of(ParseUsage(Parse(period.Body), Parse(summary.Body), DateTimeOffset.UtcNow));
    }

    /// 两个接口是两份不同的额度：前者是当前计费周期（现为每周），后者是每月
    public static Reading? ParseUsage(JsonObject? period, JsonObject? summary, DateTimeOffset at)
    {
        var windows = new List<Window>();
        if (Num(period?["billingCycleStart"]) is { } start && Num(period?["billingCycleEnd"]) is { } end && Num(Obj(period?["planUsage"])?["totalPercentUsed"]) is { } used)
            windows.Add(new(WindowKind((end - start) / 1000), used, EpochDate(end / 1000)));
        if (Num(Obj(Obj(summary?["individualUsage"])?["plan"])?["totalPercentUsed"]) is { } monthly && windows.All(window => window.Kind != Kind.Monthly))
            windows.Add(new(Kind.Monthly, monthly, IsoDate(summary?["billingCycleEnd"])));
        return Reading.From(windows, at, Capitalized(Str(summary?["membershipType"])));
    }
}
