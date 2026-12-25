using System.Text;

namespace QuotaKite.Tests;

public sealed class TokenTests : IDisposable
{
    private static readonly DateTimeOffset Now = new(DateTime.Today.AddHours(12));
    private readonly string folder = Directory.CreateTempSubdirectory("quotakite-").FullName;
    private readonly (string, string) paths = (Paths.Home, Paths.Local);
    private readonly TokenStats stats = new();

    public TokenTests() { Paths.Home = folder; Paths.Local = Path.Combine(folder, "Local"); }
    public void Dispose() { (Paths.Home, Paths.Local) = paths; Directory.Delete(folder, recursive: true); }

    private string At(string name) => Path.Combine(folder, name);
    private static string Time(DateTimeOffset time) => time.UtcDateTime.ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'");
    private static string Reply(string id, long output, DateTimeOffset? at = null) =>
        $$$$$$"""{"type":"assistant","timestamp":"{{{{{{Time(at ?? Now)}}}}}}","message":{"id":"{{{{{{id}}}}}}","usage":{"input_tokens":10,"cache_creation_input_tokens":5,"cache_read_input_tokens":100,"output_tokens":{{{{{{output}}}}}}}}}""" + "\n";
    private void Add(string name, string text) { Directory.CreateDirectory(Path.GetDirectoryName(At(name))!); File.AppendAllText(At(name), text); }
    private bool Scan(Provider provider, string marker, TokenParser parse, params string[] names) => stats.Scan([new(provider, marker, () => names.Select(At), parse)], Now);
    private bool ScanClaude(params string[] names) => Scan(Provider.Claude, "\"usage\":{", TokenLogs.Claude, names);
    private Tokens Today(Provider provider) => stats.Total(provider, 1, Now);

    [Fact]
    public void RepeatedLinesCountOnce()
    {
        Add("a", Reply("1", 1) + Reply("1", 20) + Reply("2", 5) + """{"type":"user","message":{"usage":{}}}""" + "\n");
        Assert.True(ScanClaude("a"));
        Assert.Equal(new Tokens(35 + 20, 200), Today(Provider.Claude));
        Assert.False(ScanClaude("a"));   // 没有新内容
    }

    [Fact]
    public void ReadsOnlyWhatIsNew()
    {
        var next = Reply("2", 5);
        Add("a", Reply("1", 5) + next[..30]);   // 最后一行还没写完
        ScanClaude("a");
        Assert.Equal(20, Today(Provider.Claude).New);
        Add("a", next[30..]);
        ScanClaude("a");
        Assert.Equal(40, Today(Provider.Claude).New);

        // 日志轮转后变短：从头读，已计入的时间段跳过
        File.WriteAllText(At("a"), Reply("3", 85, Now.AddMinutes(1)));
        ScanClaude("a");
        Assert.Equal(140, Today(Provider.Claude).New);
    }

    [Fact]
    public void RotatedLogsCountOnce()
    {
        Add("a", Reply("2", 5) + Reply("3", 5));
        Add("a.1", Reply("1", 5, Now.AddMinutes(-1)));
        ScanClaude("a", "a.1");
        Assert.Equal(60, Today(Provider.Claude).New);
        File.Move(At("a"), At("a.1"), overwrite: true);
        Add("a", Reply("4", 5, Now.AddMinutes(1)));
        ScanClaude("a", "a.1");
        ScanClaude("a", "a.1");
        Assert.Equal(80, Today(Provider.Claude).New);
    }

    [Fact]
    public void DaysAndRange()
    {
        Add("a", Reply("old", 5, Now.AddDays(-30)) + Reply("1", 5, Now.AddDays(-29)) + Reply("2", 5, Now.AddDays(-6)) + Reply("3", 5));
        ScanClaude("a");
        Assert.Equal([20L, 40, 60], new[] { 1, 7, 30 }.Select(days => stats.Total(null, days, Now).New));
        Assert.Equal(TokenStats.Day(29, Now), stats.FirstDay(Provider.Claude));
        Assert.Equal(120, stats.Today(Now)[Provider.Claude]);
    }

    [Fact]
    public void LongLinesAndSmallChunks()
    {
        File.WriteAllText(At("a"), "x1\n" + new string('x', 500) + "\nno\nx2\n" + new string('x', 70) + "\nx3");
        var lines = new List<string>();
        Assert.Equal(new FileInfo(At("a")).Length - 2, TokenStats.ReadLines(At("a"), 0, "x", line => lines.Add(Encoding.UTF8.GetString(line)), chunk: 16, longest: 100));
        Assert.Equal(["x1", "x2", new string('x', 70)], lines);   // 超长的行跳过，没写完的行留到下次
        Assert.Equal(7, TokenStats.ReadLines(At("missing"), 7, "x", _ => { }));
    }

    [Fact]
    public void Codex()
    {
        string Event(int total, int minute) => $$$$$$"""{"timestamp":"{{{{{{Time(Now.AddMinutes(minute))}}}}}}","payload":{"type":"token_count","info":{"total_token_usage":{"total_tokens":{{{{{{total}}}}}}},"last_token_usage":{"input_tokens":100,"cached_input_tokens":80,"output_tokens":7}}}}""" + "\n";
        Add("a", Event(107, 0) + Event(107, 1) + Event(214, 2) + $$$$$$"""{"timestamp":"{{{{{{Time(Now)}}}}}}","payload":{"type":"token_count","info":null}}""" + "\n");
        Scan(Provider.Codex, "\"token_count\"", TokenLogs.Codex, "a");
        Assert.Equal(new Tokens(54, 160), Today(Provider.Codex));
    }

    [Fact]
    public void GrokKimiAndBuddy()
    {
        long ms = Now.ToUnixTimeMilliseconds(), s = Now.ToUnixTimeSeconds();
        Add("g", $"{Time(Now)} INFO Setting token details inputTokens: 1000 outputTokens: 50 cacheReadTokens: 900\n{Time(Now)} Setting token details\n");
        Scan(Provider.Cursor, "Setting token details", TokenLogs.Grok, "g");
        Assert.Equal(new Tokens(150, 900), Today(Provider.Cursor));

        Add("k", $$$$$$"""{"type":"usage.record","usage":{"inputOther":1200,"output":300,"inputCacheRead":8000,"inputCacheCreation":10},"time":{{{{{{ms}}}}}}}""" + "\n");
        Scan(Provider.Kimi, "\"usage.record\"", TokenLogs.Kimi, "k");
        Add("o", $$$$$$"""{"timestamp":{{{{{{s}}}}}}.42,"message":{"type":"StatusUpdate","payload":{"token_usage":{"input_other":5,"output":2,"input_cache_read":7,"input_cache_creation":1},"message_id":"x"}}}""" + "\n"
            + $$$$$$"""{"timestamp":{{{{{{s}}}}}},"message":{"type":"StatusUpdate","payload":{"token_usage":null}}}""" + "\n"
            + $$$$$$"""{"timestamp":{{{{{{s}}}}}},"message":{"type":"SubagentEvent","payload":{"event":{"type":"StatusUpdate"}}}}""" + "\n");
        Scan(Provider.Kimi, "\"StatusUpdate\"", TokenLogs.OldKimi, "o");
        Assert.Equal(new Tokens(1518, 8007), Today(Provider.Kimi));

        string Step(int id, int step) => $$$$$$"""{"id":"{{{{{{id}}}}}}","timestamp":{{{{{{ms}}}}}},"providerData":{"messageId":"m","stepSeq":{{{{{{step}}}}}},"rawUsage":{"prompt_tokens":1200,"completion_tokens":34,"prompt_cache_hit_tokens":1000}}}""" + "\n";
        Add("b", Step(1, 1) + Step(2, 1) + Step(3, 2));   // 同一步的两行只算一次
        Scan(Provider.WorkBuddy, "\"rawUsage\"", TokenLogs.Buddy, "b");
        Assert.Equal(new Tokens(468, 2000), Today(Provider.WorkBuddy));
    }

    [Fact]
    public void OfficialUsage()
    {
        var today = Now.ToUnixTimeMilliseconds();
        string Event(long time, int input) => $$$$$$"""{"timestamp":"{{{{{{time}}}}}}","tokenUsage":{"inputTokens":{{{{{{input}}}}}},"outputTokens":2,"cacheWriteTokens":3,"cacheReadTokens":1000}}""";
        var days = new Dictionary<string, Tokens>();
        var page = Json.Parse("{\"usageEventsDisplay\":[" + string.Join(",", Event(today, 5), Event(today, 10), Event(today - 86_400_000, 5), "{\"timestamp\":\"1\"}") + "]}")!;
        Assert.Equal(4, CursorSource.AddUsage(page, days));
        string day = TokenStats.Day(0, Now), before = TokenStats.Day(1, Now);
        Assert.Equal((new Tokens(25, 2000), new Tokens(10, 1000)), (days[day], days[before]));

        stats.Days = new() { [day] = new() { [Provider.Cursor] = new(30, 5000) }, [before] = new() { [Provider.Cursor] = new(1, 1), [Provider.Codex] = new(7, 0) } };
        Assert.True(stats.UpdateOfficial(Now, _ => new(days)));
        var shown = stats.Snapshot();
        Assert.Equal((new Tokens(30, 5000), new Tokens(10, 1000), new Tokens(7, 0)), (shown.Days[day][Provider.Cursor], shown.Days[before][Provider.Cursor], shown.Days[before][Provider.Codex]));   // Each day uses the larger one
        Assert.False(stats.UpdateOfficial(Now, _ => null));
        Assert.Equal(days, stats.Official);   // A failed query keeps the old values
        Assert.True(stats.UpdateOfficial(Now, since => { Assert.Equal(before, TokenStats.Day(since.Date)); return new() { [day] = new(1, 0) }; }));
        Assert.Equal(new Tokens(1, 0), Assert.Single(stats.Official).Value);   // Days read again use the new values
    }

    /// 完整走一遍：找到日志、统计、保存、重启后接着读、关闭后删除
    [Fact]
    public async Task CounterKeepsProgress()
    {
        Add(Path.Combine(".claude", "projects", "p", "s", "a.jsonl"), Reply("1", 5, DateTimeOffset.Now));
        var gate = new object();
        async Task<TokenCounter> Count(long expected)
        {
            var counter = new TokenCounter(action => { lock (gate) action(); });
            lock (gate) counter.Start();
            for (var i = 0; i < 100; i++)
            {
                lock (gate) if (!counter.IsScanning && counter.Stats.Total(Provider.Claude, 2, DateTimeOffset.Now).New == expected) return counter;
                await Task.Delay(50);
            }
            throw new TimeoutException($"没有等到 {expected}");
        }
        (await Count(20)).Dispose();
        var file = Path.Combine(Paths.Support, "tokens.json");
        Assert.All(["input_tokens", "projects", "a.jsonl"], text => Assert.DoesNotContain(text, File.ReadAllText(file)));   // 不留内容和路径
        Add(Path.Combine(".claude", "projects", "p", "s", "a.jsonl"), Reply("2", 5, DateTimeOffset.Now));
        var last = await Count(40);
        lock (gate) last.Stop();
        for (var i = 0; i < 100 && File.Exists(file); i++) await Task.Delay(50);
        Assert.False(File.Exists(file));
    }

    [Fact]
    public void ShortNumbers() => Assert.Equal(["0", "950", "1.0K", "12K", "1.0M", "7.0M", "31M", "1.7B", "12B"], new long[] { 0, 950, 1000, 12_300, 999_900, 6_960_000, 31_000_000, 1_700_000_000, 12_000_000_000 }.Select(Format.Short));
}
