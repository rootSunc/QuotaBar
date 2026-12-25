using System.Security.Cryptography;
using System.Text;
using System.Text.Json.Serialization;

namespace QuotaKite;

/// Token 数量，只求大致准确。New 是新处理的：输入（未命中缓存）+ 缓存写入 + 输出；
/// Cached is context re-read from the cache. Every request reads it again, so it is most of the total
public readonly record struct Tokens(long New, long Cached)
{
    /// The main number in the UI, counted the same way as the vendors' own sites
    [JsonIgnore] public long All => New + Cached;
    public static Tokens operator +(Tokens a, Tokens b) => new(a.New + b.New, a.Cached + b.Cached);
}

/// 日志里的一次用量记录。同一文件里相邻的两条 Key 相同，表示是同一次请求
public sealed record TokenSample(DateTimeOffset At, string Key, Tokens Tokens);

public delegate TokenSample? TokenParser(ReadOnlySpan<byte> line);
/// 一种会话日志。只解析含有 Marker 的行
public sealed record TokenLog(Provider Provider, string Marker, Func<IEnumerable<string>> Files, TokenParser Parse);

/// 按天累计的用量，以及每个日志读到了哪里。两者一起保存，中途退出也不会重复计算
public sealed class TokenStats
{
    public sealed class Cursor
    {
        public long Offset { get; set; }
        public DateTime Modified { get; set; }
        /// 最后一条记录，用来识别重复
        public DateTimeOffset? At { get; set; }
        public string? Key { get; set; }
        public Tokens Tokens { get; set; }
    }

    /// 日期（本地时区，2026-12-25）→ 产品 → 用量
    public Dictionary<string, Dictionary<Provider, Tokens>> Days { get; set; } = [];
    /// 以路径的摘要为键：路径里有项目名，不写到磁盘
    public Dictionary<string, Cursor> Files { get; set; } = [];
    private static string Id(string path) => Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(path)))[..16];

    /// Daily usage from Cursor's official records, and when it was last read. Local logs cover only Grok Bot and aren't kept for long
    public Dictionary<string, Tokens> Official { get; set; } = [];
    public DateTimeOffset OfficialAt { get; set; }

    public const int Span = 30;

    /// fetch returns daily usage since a given time, or null on failure. Only the last day already read is read again
    public bool UpdateOfficial(DateTimeOffset now, Func<DateTimeOffset, Dictionary<string, Tokens>?> fetch)
    {
        var oldest = now.ToLocalTime().Date.AddDays(1 - Span);
        var last = OfficialAt == default ? oldest : OfficialAt.ToLocalTime().Date.AddDays(-1);
        var since = last > oldest ? last : oldest;
        if (fetch(new DateTimeOffset(since)) is not { } found) return false;
        foreach (var (day, tokens) in Official)
            if (string.CompareOrdinal(day, Day(oldest)) >= 0 && string.CompareOrdinal(day, Day(since)) < 0) found.TryAdd(day, tokens);
        (Official, OfficialAt) = (found, now);
        return true;
    }

    /// 从今天往前数第 back 天
    public static string Day(int back, DateTimeOffset now) => Day(now.ToLocalTime().Date.AddDays(-back));
    public static string Day(DateTime date) => date.ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture);

    // 查询

    /// 最近几天的合计，含今天；provider 为 null 时合计所有产品
    public Tokens Total(Provider? provider, int days, DateTimeOffset now)
    {
        var sum = new Tokens();
        for (var back = 0; back < days; back++)
            if (Days.TryGetValue(Day(back, now), out var day))
                foreach (var (key, tokens) in day) if (provider == null || key == provider) sum += tokens;
        return sum;
    }
    public List<Provider> Providers => ProviderInfo.All.Where(provider => Days.Values.Any(day => day.ContainsKey(provider))).ToList();
    /// 有记录的产品今天的数量，没用过的为 0
    public Dictionary<Provider, long> Today(DateTimeOffset now) => Providers.ToDictionary(provider => provider, provider => Total(provider, 1, now).All);
    public string? FirstDay(Provider provider) => Days.Where(day => day.Value.ContainsKey(provider)).Min(day => day.Key);
    /// A copy for the UI with only the daily numbers. Each day uses the larger of the local and official totals, so usage in both isn't counted twice
    public TokenStats Snapshot()
    {
        var days = Days.ToDictionary(day => day.Key, day => new Dictionary<Provider, Tokens>(day.Value));
        foreach (var (name, tokens) in Official)
        {
            if (!days.TryGetValue(name, out var day)) days[name] = day = [];
            if (tokens.All > day.GetValueOrDefault(Provider.Cursor).All) day[Provider.Cursor] = tokens;
        }
        return new() { Days = days };
    }

    // 读日志

    /// 读取新增的部分，返回是否有变化
    public bool Scan(IEnumerable<TokenLog> logs, DateTimeOffset now, CancellationToken cancel = default, Action? progress = null)
    {
        var oldest = new DateTimeOffset(now.ToLocalTime().Date.AddDays(1 - Span));
        var found = new List<(TokenLog Log, FileInfo File)>();
        // 目录列表里的大小在文件关闭前可能是旧的，所以逐个文件查
        foreach (var log in logs)
            foreach (var path in log.Files())
                // 按路径记位置，所以轮转出来的 .1 只在首次统计时读，之后它的内容都已计入
                if (!(path.EndsWith(".1", StringComparison.Ordinal) && Files.ContainsKey(Id(path[..^2]))) && new FileInfo(path) is { Exists: true } file && file.LastWriteTimeUtc >= oldest.UtcDateTime && Files.GetValueOrDefault(Id(path))?.Offset != file.Length) found.Add((log, file));

        var changed = false;
        foreach (var (log, file) in found.OrderByDescending(item => item.File.LastWriteTimeUtc))
        {
            if (cancel.IsCancellationRequested) return changed;
            var id = Id(file.FullName);
            var known = Files.TryGetValue(id, out var cursor);
            cursor ??= new();
            // 文件变短说明被重写或轮转过，从头读，跳过已经计入的时间段
            var counted = file.Length < cursor.Offset ? cursor.At : null;
            if (file.Length < cursor.Offset) cursor.Offset = 0;
            var start = cursor.Offset;
            cursor.Modified = file.LastWriteTimeUtc;
            cursor.Offset = ReadLines(file.FullName, start, log.Marker, line =>
            {
                if (log.Parse(line) is not { } sample || sample.At < oldest || sample.At <= counted) return;
                // 同一次请求会写多行，数字只增不减，只补差额
                var previous = sample.Key == cursor.Key ? cursor.Tokens : default;
                var added = new Tokens(Math.Max(0, sample.Tokens.New - previous.New), Math.Max(0, sample.Tokens.Cached - previous.Cached));
                (cursor.At, cursor.Key, cursor.Tokens) = (sample.At, sample.Key, previous + added);
                if (added == default) return;
                var name = Day(sample.At.ToLocalTime().Date);
                if (!Days.TryGetValue(name, out var day)) Days[name] = day = [];
                day[log.Provider] = day.GetValueOrDefault(log.Provider) + added;
            });
            changed |= cursor.Offset != start || !known;
            Files[id] = cursor;
            progress?.Invoke();
        }
        // 很久没动的日志不再记位置；万一又被写入，其中的旧记录会因超过 30 天而忽略
        if (changed) foreach (var path in Files.Where(item => item.Value.Modified < oldest.UtcDateTime.AddDays(-5)).Select(item => item.Key).ToList()) Files.Remove(path);
        return changed;
    }

    public delegate void LineReader(ReadOnlySpan<byte> line);

    /// 从 offset 起逐行读取含 marker 的完整行，返回最后一个换行之后的位置。没写完的行留到下次
    public static long ReadLines(string path, long offset, string marker, LineReader body, int chunk = 1 << 18, int longest = 8 << 20)
    {
        var mark = Encoding.UTF8.GetBytes(marker);
        var consumed = offset;
        try
        {
            using var file = new FileStream(path, new FileStreamOptions { Mode = FileMode.Open, Access = FileAccess.Read, Share = FileShare.ReadWrite | FileShare.Delete, BufferSize = 0 });
            file.Seek(offset, SeekOrigin.Begin);
            var buffer = new byte[chunk * 2];
            var held = 0;
            var skipping = false;   // 正在跳过一个超长的行
            while (true)
            {
                if (held + chunk > buffer.Length) Array.Resize(ref buffer, buffer.Length * 2);
                var count = file.Read(buffer, held, chunk);
                if (count == 0) return consumed;
                int end = held + count, line = 0, search = held;
                while (buffer.AsSpan(search, end - search).IndexOf((byte)'\n') is >= 0 and var next)
                {
                    var stop = search + next;
                    var text = buffer.AsSpan(line, stop - line);
                    if (!skipping && text.IndexOf(mark) >= 0) body(text);
                    skipping = false;
                    line = search = stop + 1;
                }
                consumed += line;
                held = end - line;
                if (held > longest || (skipping && line == 0))
                {
                    consumed += held;
                    held = 0;
                    skipping = true;
                }
                else if (line > 0) Buffer.BlockCopy(buffer, line, buffer, 0, held);
            }
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { return consumed; }
    }
}

/// 各家日志的位置和格式
public static class TokenLogs
{
    public static IReadOnlyList<TokenLog> All { get; } =
    [
        new(Provider.Claude, "\"usage\":{", () => Json([Paths.InHome(".claude", "projects"), .. Settings.AddedHomes(Provider.Claude).Select(home => Path.Combine(home, "projects"))]), Claude),
        new(Provider.Codex, "\"token_count\"", () => Json([Paths.InHome(".codex", "sessions"), .. Settings.AddedHomes(Provider.Codex).Select(home => Path.Combine(home, "sessions"))]), Codex),
        new(Provider.Kimi, "\"usage.record\"", () => Json([Paths.InHome(".kimi-code", "sessions")]), Kimi),
        new(Provider.Kimi, "\"StatusUpdate\"", () => Json([Paths.InHome(".kimi", "sessions")]), OldKimi),
        new(Provider.WorkBuddy, "\"rawUsage\"", () => Json(new[] { ".workbuddy", ".workbuddy-ai", ".codebuddy" }.Select(name => Paths.InHome(name, "projects"))), Buddy),
        new(Provider.Cursor, "Setting token details", () => new[] { "daemon.log", "daemon.log.1" }.Select(name => Paths.InHome(".grok", "agent-host-daemon", name)), Grok),
    ];

    private static readonly EnumerationOptions Deep = new() { RecurseSubdirectories = true, IgnoreInaccessible = true };
    private static List<string> Json(IEnumerable<string> roots)
    {
        var files = new List<string>();
        foreach (var root in roots.Where(Directory.Exists))
            try { files.AddRange(Directory.EnumerateFiles(root, "*.jsonl", Deep)); }
            catch (Exception e) when (e is IOException or UnauthorizedAccessException) { }   // 读取途中目录被删
        return files;
    }

    private static long Count(JsonNode? node) => Num(node) is > 0 and < 1e15 and var value ? (long)value : 0;

    /// 一条回复按内容块写成多行，每行都带用量
    public static TokenSample? Claude(ReadOnlySpan<byte> line)
    {
        var root = Parse(line);
        var message = Obj(root?["message"]);
        if (Str(root?["type"]) != "assistant" || IsoDate(root!["timestamp"]) is not { } at || Str(message?["id"]) is not { } id || Obj(message!["usage"]) is not { } usage) return null;
        return new(at, id, new(Count(usage["input_tokens"]) + Count(usage["cache_creation_input_tokens"]) + Count(usage["output_tokens"]), Count(usage["cache_read_input_tokens"])));
    }

    /// 累计值没变的事件是重复通知
    public static TokenSample? Codex(ReadOnlySpan<byte> line)
    {
        var root = Parse(line);
        var payload = Obj(root?["payload"]);
        var info = Obj(payload?["info"]);
        if (Str(payload?["type"]) != "token_count" || IsoDate(root!["timestamp"]) is not { } at || Obj(info?["last_token_usage"]) is not { } usage || Obj(info!["total_token_usage"]) is not { } total) return null;
        var cached = Count(usage["cached_input_tokens"]);
        return new(at, Count(total["total_tokens"]).ToString(), new(Math.Max(0, Count(usage["input_tokens"]) - cached) + Count(usage["output_tokens"]), cached));
    }

    /// Kimi Code：每次请求一条。没有请求 ID，用时间和数字代替
    public static TokenSample? Kimi(ReadOnlySpan<byte> line)
    {
        var root = Parse(line);
        if (Str(root?["type"]) != "usage.record" || EpochDate(Num(root!["time"]) / 1000) is not { } at || Obj(root["usage"]) is not { } usage) return null;
        var tokens = new Tokens(Count(usage["inputOther"]) + Count(usage["inputCacheCreation"]) + Count(usage["output"]), Count(usage["inputCacheRead"]));
        return new(at, $"{at.ToUnixTimeMilliseconds()}/{tokens.New}/{tokens.Cached}", tokens);
    }

    /// 旧版 kimi-cli。子代理的用量在它自己的文件里，主文件里包了一层的副本不算
    public static TokenSample? OldKimi(ReadOnlySpan<byte> line)
    {
        var root = Parse(line);
        var message = Obj(root?["message"]);
        var payload = Obj(message?["payload"]);
        if (Str(message?["type"]) != "StatusUpdate" || EpochDate(Num(root!["timestamp"])) is not { } at || Obj(payload?["token_usage"]) is not { } usage) return null;
        return new(at, Str(payload!["message_id"]) ?? at.ToUnixTimeMilliseconds().ToString(), new(Count(usage["input_other"]) + Count(usage["input_cache_creation"]) + Count(usage["output"]), Count(usage["input_cache_read"])));
    }

    /// WorkBuddy 和 CodeBuddy CLI：同一步可能写成回复和工具调用两行。输入已含缓存
    public static TokenSample? Buddy(ReadOnlySpan<byte> line)
    {
        var root = Parse(line);
        var data = Obj(root?["providerData"]);
        if (EpochDate(Num(root?["timestamp"]) / 1000) is not { } at || Obj(data?["rawUsage"]) is not { } usage) return null;
        var step = Str(data!["messageId"]) is { } id && Num(data["stepSeq"]) is { } number ? $"{id}/{(long)number}" : null;
        var cached = Count(usage["prompt_cache_hit_tokens"]);
        return new(at, step ?? Str(root!["id"]) ?? at.ToUnixTimeMilliseconds().ToString(), new(Math.Max(0, Count(usage["prompt_tokens"]) - cached) + Count(usage["completion_tokens"]), cached));
    }

    /// Grok Bot 的运行日志，每次请求一行，不是 JSON
    public static TokenSample? Grok(ReadOnlySpan<byte> line)
    {
        var text = Encoding.UTF8.GetString(line);
        long? Value(string name)
        {
            var start = text.LastIndexOf($" {name}: ", StringComparison.Ordinal);
            if (start < 0) return null;
            var digits = text.AsSpan(start + name.Length + 3);
            var end = digits.IndexOfAnyExceptInRange('0', '9');
            return long.TryParse(end < 0 ? digits : digits[..end], out var value) ? value : null;
        }
        // 开头是 UTC 时间，精确到秒即可
        if (text.Length < 19 || IsoDate(text[..19] + "Z") is not { } at || Value("inputTokens") is not { } input || Value("outputTokens") is not { } output) return null;
        var cached = Value("cacheReadTokens") ?? 0;
        return new(at, $"{input}/{output}/{cached}", new(Math.Max(0, input - cached) + output, cached));
    }
}
