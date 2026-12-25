using System.Text;

namespace QuotaKite;

/// 每轮对话都会把额度写进会话日志，读日志末尾即可；日志太旧时用 `codex app-server` 查询。
public sealed class CodexSource : Source
{
    public override IEnumerable<string> Watched => Homes(Provider.Codex).Select(home => Path.Combine(Root(home), "sessions"));
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(15);

    public static string Root(string? home) => home ?? Paths.InHome(".codex");

    public override IEnumerable<Account> Discover(Settings settings) => Homes(Provider.Codex).Select(home =>
    {
        var tokens = Obj(Files.ReadJson(Path.Combine(Root(home), "auth.json"))?["tokens"]);
        if (Str(tokens?["account_id"]) is not { } id) return null;
        var claims = JwtClaims(Str(tokens!["id_token"]));
        // 同一工作区里可以有多个用户，额度按用户算
        var user = Str(Obj(claims?["https://api.openai.com/auth"])?["chatgpt_user_id"]);
        return new Account(Provider.Codex, user == null ? id : id + "_" + user, Str(claims?["email"]) ?? "", home, home == null);
    }).OfType<Account>();

    public override Reading? Local(Account account, Settings settings, IReadOnlySet<string>? changed)
    {
        var since = settings.Seen.TryGetValue(Root(account.Home), out var seen) && seen.Id == account.Id ? seen.Since : DateTimeOffset.MinValue;
        var sessions = Path.Combine(Root(account.Home), "sessions");
        // 一天可能有上千个日志，有变化通知时只读变化的那几个
        var logs = changed == null ? RecentLogs(sessions)
            : changed.Where(path => path.StartsWith(sessions + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase) && path.EndsWith(".jsonl", StringComparison.OrdinalIgnoreCase))
                .Select(path => (path, at: Files.Modified(path))).Where(x => x.at != null).Select(x => (x.path, x.at!.Value)).OrderByDescending(x => x.Value);
        Reading? best = null;
        foreach (var (path, modified) in logs)
        {
            if (modified <= best?.At) break;
            if (Tail(path) is { } reading && reading.At >= since && (best == null || reading.At > best.At)) best = reading;
        }
        return best;
    }

    /// 最近 8 天里最后写入的几个日志，新的在前
    private static IEnumerable<(string, DateTimeOffset)> RecentLogs(string sessions)
    {
        var files = new List<(string Path, DateTimeOffset At)>();
        for (var back = 0; back < 8 && files.Count < 6; back++)
        {
            var day = DateTime.Now.AddDays(-back);
            var folder = new DirectoryInfo(Path.Combine(sessions, $"{day.Year:0000}", $"{day.Month:00}", $"{day.Day:00}"));
            try { if (folder.Exists) files.AddRange(folder.EnumerateFiles("*.jsonl").Select(file => (file.FullName, new DateTimeOffset(file.LastWriteTimeUtc)))); }
            catch (Exception e) when (e is IOException or UnauthorizedAccessException) { }
        }
        return files.OrderByDescending(file => file.At).Take(6);
    }

    private static Reading? Tail(string path)
    {
        try
        {
            using var file = Files.Open(path);
            foreach (var length in new[] { 65536, 524288 })
            {
                var size = file.Length;
                file.Position = Math.Max(0, size - length);
                var data = new byte[size - file.Position];
                var count = file.ReadAtLeast(data, data.Length, throwOnEndOfStream: false);
                if (LastReading(Encoding.UTF8.GetString(data, 0, count)) is { } reading) return reading;
                if (size <= length) break;
            }
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { }
        return null;
    }

    /// 从后往前找最后一条 Codex 主额度；其他模型的单独额度跳过
    public static Reading? LastReading(string text)
    {
        for (var end = text.Length; end > 0;)
        {
            var hit = text.LastIndexOf("\"rate_limits\":{", end - 1, StringComparison.Ordinal);
            if (hit < 0) return null;
            var start = text.LastIndexOf('\n', hit) + 1;
            var stop = text.IndexOf('\n', hit);
            var line = Parse(text[start..(stop < 0 ? text.Length : stop)]);
            if (IsoDate(line?["timestamp"]) is { } at && Obj(Obj(line!["payload"])?["rate_limits"]) is { } limits
                && Str(limits["limit_id"]) is null or "codex" && ParseLimits(limits, at) is { } reading) return reading;
            end = start;
        }
        return null;
    }

    /// 日志用下划线命名，app-server 用驼峰命名
    public static Reading? ParseLimits(JsonObject? limits, DateTimeOffset at) => Reading.From(new[] { "primary", "secondary" }.Select(name =>
        Obj(limits?[name]) is { } item && Num(item["used_percent"] ?? item["usedPercent"]) is { } used
            ? new Window(WindowKind((Num(item["window_minutes"] ?? item["windowDurationMins"]) ?? 0) * 60), used, EpochDate(Num(item["resets_at"] ?? item["resetsAt"]))) : null),
        at, Capitalized(Str(limits?["plan_type"] ?? limits?["planType"])));

    public override FetchResult Remote(Account account)
    {
        if (Tool.Find("codex") is not { } codex) return Failure.MissingTool("codex");
        const string input = """
            {"id":1,"method":"initialize","params":{"clientInfo":{"name":"quota-reader","version":"1"}}}
            {"method":"initialized"}
            {"id":2,"method":"account/rateLimits/read"}

            """;
        JsonObject? answer = null;
        Tool.Run(codex, ["-s", "read-only", "-a", "never", "app-server"], TimeSpan.FromSeconds(15), account.Home == null ? null : new() { ["CODEX_HOME"] = account.Home }, input.ReplaceLineEndings("\n"), data =>
        {
            if (data[^1] != '\n') return false;
            answer = Encoding.UTF8.GetString(data).Split('\n').Select(line => Parse(line)).FirstOrDefault(line => Num(line?["id"]) == 2);
            return answer != null;
        });
        if (answer == null) return Failure.Timeout;
        return FetchResult.Of(ParseLimits(Obj(Obj(answer["result"])?["rateLimits"]), DateTimeOffset.UtcNow), Failure.QueryFailed);
    }
}
