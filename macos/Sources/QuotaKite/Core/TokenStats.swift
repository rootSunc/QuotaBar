import Foundation

/// Token 数量，只求大致准确
struct Tokens: Decodable, Equatable {
    /// 新处理的：输入（未命中缓存）+ 缓存写入 + 输出
    var new = 0
    /// Context re-read from the cache. Every request reads it again, so it is most of the total
    var cached = 0
    /// The main number in the UI, counted the same way as the vendors' own sites
    var total: Int { new + cached }

    static func + (a: Tokens, b: Tokens) -> Tokens { Tokens(new: a.new + b.new, cached: a.cached + b.cached) }
}

/// 日志里的一次用量记录
struct TokenSample: Equatable {
    var at: Date
    /// 同一文件里相邻的两条 key 相同，表示是同一次请求
    var key: String
    var tokens: Tokens
}

/// 一种会话日志。`files` 和 `parse` 在后台队列调用
struct TokenLog {
    var provider: Provider
    /// 只解析含有这段文字的行
    var marker: String
    var files: () -> [String]
    var parse: (Data) -> TokenSample?
}

/// 按天累计的用量，以及每个日志读到了哪里。两者一起保存，中途退出也不会重复计算
struct TokenStats: Decodable {
    struct Cursor: Decodable {
        var offset: UInt64 = 0
        var modified = Date.distantPast
        /// 最后一条记录，用来识别重复
        var at: Date?
        var key: String?
        var tokens = Tokens()
    }

    /// 日期（本地时区，2026-12-25）→ 产品 → 用量
    var days: [String: [String: Tokens]] = [:]
    /// 以 inode 为键：日志轮转、归档时改名不影响
    var files: [String: Cursor] = [:]

    /// Daily usage from Cursor's official records, and when it was last read. Local logs cover only Grok Bot and aren't kept for long
    var official: [String: Tokens]?
    var officialAt: Date?

    static let span = 30

    /// Each day uses the larger of the local and official totals, so usage in both isn't counted twice
    var merged: [String: [String: Tokens]] {
        var result = days
        for (day, tokens) in official ?? [:] where tokens.total > result[day]?[Provider.cursor.rawValue]?.total ?? 0 { result[day, default: [:]][Provider.cursor.rawValue] = tokens }
        return result
    }

    /// `fetch` returns daily usage since a given time, or nil on failure. Only the last day already read is read again
    mutating func updateOfficial(now: Date = Date(), fetch: (Date) -> [String: Tokens]?) -> Bool {
        let calendar = Calendar(identifier: .gregorian), oldest = calendar.date(byAdding: .day, value: 1 - Self.span, to: now)!
        let since = calendar.startOfDay(for: max(oldest, officialAt?.addingTimeInterval(-86400) ?? .distantPast))
        guard let found = fetch(since) else { return false }
        let kept = (official ?? [:]).filter { $0.key >= Self.day(oldest) && $0.key < Self.day(since) }
        official = kept.merging(found) { $1 }
        officialAt = now
        return true
    }

    static func day(_ date: Date) -> String {
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }
    /// 从今天往前数第 `back` 天
    static func day(back: Int, now: Date = Date()) -> String { day(Calendar(identifier: .gregorian).date(byAdding: .day, value: -back, to: now)!) }

    /// 早先的试用版把 Grok Bot 单独记，现在并入 Grok / Cursor
    mutating func mergeGrok() {
        for (day, var values) in days {
            guard let old = values.removeValue(forKey: Provider.grok.rawValue) else { continue }
            values[Provider.cursor.rawValue] = (values[Provider.cursor.rawValue] ?? Tokens()) + old
            days[day] = values
        }
    }

    // MARK: 查询

    /// 最近几天的合计，含今天；`provider` 为 nil 时合计所有产品
    func total(_ provider: Provider? = nil, days count: Int, now: Date = Date()) -> Tokens {
        (0..<count).reduce(Tokens()) { sum, back in
            let day = days[Self.day(back: back, now: now)] ?? [:]
            return sum + (provider.map { day[$0.rawValue] ?? Tokens() } ?? day.values.reduce(Tokens(), +))
        }
    }
    /// 有记录的产品今天的数量，没用过的为 0
    var today: [Provider: Int] { Dictionary(uniqueKeysWithValues: providers.map { ($0, total($0, days: 1).total) }) }
    var providers: [Provider] { Provider.allCases.filter { provider in days.values.contains { $0[provider.rawValue] != nil } } }
    func firstDay(_ provider: Provider) -> String? { days.filter { $0.value[provider.rawValue] != nil }.keys.min() }

    // MARK: 读日志

    /// 读取新增的部分。返回是否有变化；`isCancelled` 为真时提前停下，此时不应保存
    mutating func scan(_ logs: [TokenLog] = tokenLogs, now: Date = Date(), isCancelled: () -> Bool = { false }, progress: (TokenStats) -> Void = { _ in }) -> Bool {
        let calendar = Calendar(identifier: .gregorian)
        let oldest = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1 - Self.span, to: now)!)
        var found: [(log: TokenLog, path: String, id: String, size: UInt64, modified: Date)] = []
        for log in logs {
            autoreleasepool {
                for path in log.files() {
                    var info = stat()
                    guard stat(path, &info) == 0 else { continue }
                    let modified = Date(timeIntervalSince1970: Double(info.st_mtimespec.tv_sec) + Double(info.st_mtimespec.tv_nsec) / 1e9)
                    let id = String(info.st_ino), size = UInt64(info.st_size)
                    if modified >= oldest, files[id]?.offset != size { found.append((log, path, id, size, modified)) }
                }
            }
        }
        var changed = false, shown = Date()
        for file in found.sorted(by: { $0.modified > $1.modified }) {
            if isCancelled() { return false }
            var cursor = files[file.id] ?? Cursor()
            // 文件变短说明被重写过，从头读，跳过已经计入的时间段
            let counted = file.size < cursor.offset ? cursor.at : nil
            if file.size < cursor.offset { cursor.offset = 0 }
            let start = cursor.offset
            cursor.modified = file.modified
            cursor.offset = readLines(file.path, from: start, containing: file.log.marker) { line in
                guard let sample = file.log.parse(line), sample.at >= oldest, counted.map({ sample.at > $0 }) ?? true else { return }
                // 同一次请求会写多行，数字只增不减，只补差额
                let previous = sample.key == cursor.key ? cursor.tokens : Tokens()
                let added = Tokens(new: max(0, sample.tokens.new - previous.new), cached: max(0, sample.tokens.cached - previous.cached))
                cursor.at = sample.at
                cursor.key = sample.key
                cursor.tokens = Tokens(new: previous.new + added.new, cached: previous.cached + added.cached)
                if added != Tokens() { days[Self.day(sample.at), default: [:]][file.log.provider.rawValue, default: Tokens()] = (days[Self.day(sample.at)]?[file.log.provider.rawValue] ?? Tokens()) + added }
            }
            changed = changed || cursor.offset != start || files[file.id] == nil
            files[file.id] = cursor
            if -shown.timeIntervalSinceNow > 1 { shown = Date(); progress(self) }
        }
        // 很久没动的日志不再记位置；万一又被写入，其中的旧记录会因超过 30 天而忽略
        let stale = oldest.addingTimeInterval(-5 * 86400)
        if changed { files = files.filter { $0.value.modified >= stale } }
        return changed
    }
}

/// 从 `offset` 起逐行读取含 `marker` 的完整行（传入的数据只在 `body` 里有效），返回最后一个换行之后的位置。没写完的行留到下次
func readLines(_ path: String, from offset: UInt64, containing marker: String, chunk: Int = 1 << 18, longest: Int = 8 << 20, _ body: (Data) -> Void) -> UInt64 {
    let file = open(path, O_RDONLY)
    guard file >= 0 else { return offset }
    defer { close(file) }
    guard lseek(file, off_t(offset), SEEK_SET) >= 0 else { return offset }
    let marker = Array(marker.utf8)
    // 用 mmap 而不是 malloc：malloc 会留着释放掉的大块内存，多占约 20MB
    func allocate(_ size: Int) -> UnsafeMutableRawPointer? {
        let memory = mmap(nil, size, PROT_READ | PROT_WRITE, MAP_ANON | MAP_PRIVATE, -1, 0)
        return memory == MAP_FAILED ? nil : memory
    }
    var capacity = chunk * 2
    guard var buffer = allocate(capacity) else { return offset }
    defer { munmap(buffer, capacity) }
    var held = 0, consumed = offset, skipping = false   // skipping：正在跳过一个超长的行
    while true {
        if held + chunk > capacity {
            guard let bigger = allocate(capacity * 2) else { return consumed }
            bigger.copyMemory(from: buffer, byteCount: held)
            munmap(buffer, capacity)
            buffer = bigger
            capacity *= 2
        }
        let count = read(file, buffer + held, chunk)
        guard count > 0 else { return consumed }
        let end = held + count
        var line = 0, search = held
        while let newline = memchr(buffer + search, 10, end - search) {
            let stop = UnsafeRawPointer(newline) - UnsafeRawPointer(buffer)
            if !skipping, memmem(buffer + line, stop - line, marker, marker.count) != nil { autoreleasepool { body(Data(bytesNoCopy: buffer + line, count: stop - line, deallocator: .none)) } }
            skipping = false
            line = stop + 1
            search = line
        }
        consumed += UInt64(line)
        held = end - line
        if held > longest || (skipping && line == 0) {
            consumed += UInt64(held)
            held = 0
            skipping = true
        } else if line > 0, held > 0 { memmove(buffer, buffer + line, held) }
    }
}

// MARK: Saving

/// One tab-separated record per line. Not JSON: coding thousands of positions creates many small objects whose memory isn't returned after they are freed, about 7MB
extension TokenStats {
    private static let header = "quotakite-tokens 1"

    /// Returns nil if the file is missing or incomplete. Counting from scratch is better than losing positions and counting twice
    init?(path: String) {
        guard let file = fopen(path, "r") else { return nil }
        var line: UnsafeMutablePointer<CChar>?, capacity = 0
        defer { free(line); fclose(file) }
        func next() -> [Substring]? {
            let length = getline(&line, &capacity, file)
            guard length > 0, let line, line[length - 1] == 10 else { return nil }
            line[length - 1] = 0
            return String(cString: line).split(separator: "\t", omittingEmptySubsequences: false)
        }
        guard let format = next(), format == [Self.header[...]] || format == ["quotabar-tokens 1"] else { return nil }
        while let part = next() {
            if part == ["end"] { return }
            if part.count == 5, part[0] == "day", let new = Int(part[3]), let cached = Int(part[4]) {
                days[String(part[1]), default: [:]][String(part[2])] = Tokens(new: new, cached: cached)
            } else if part.count == 2, part[0] == "officialAt", let time = Double(part[1]) {
                officialAt = Date(timeIntervalSinceReferenceDate: time)
            } else if part.count == 4, part[0] == "official", let new = Int(part[2]), let cached = Int(part[3]) {
                official = (official ?? [:]).merging([String(part[1]): Tokens(new: new, cached: cached)]) { $1 }
            } else if part.count == 8, part[0] == "log", let offset = UInt64(part[2]), let modified = Double(part[3]), let new = Int(part[5]), let cached = Int(part[6]) {
                files[String(part[1])] = Cursor(offset: offset, modified: Date(timeIntervalSinceReferenceDate: modified), at: Double(part[4]).map(Date.init(timeIntervalSinceReferenceDate:)),
                                                key: part[7].isEmpty ? nil : String(part[7]), tokens: Tokens(new: new, cached: cached))
            } else { return nil }
        }
        return nil
    }

    /// Writes a temporary file, then renames it. Readable only by the user
    @discardableResult func save(to path: String) -> Bool {
        let temp = path + ".tmp"
        try? FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        unlink(temp)
        let descriptor = open(temp, O_WRONLY | O_CREAT | O_EXCL, 0o600)
        guard descriptor >= 0 else { return false }
        guard let file = fdopen(descriptor, "w") else { close(descriptor); unlink(temp); return false }
        fputs(Self.header + "\n", file)
        for (day, values) in days {
            for (provider, tokens) in values { fputs("day\t\(day)\t\(provider)\t\(tokens.new)\t\(tokens.cached)\n", file) }
        }
        if let officialAt { fputs("officialAt\t\(officialAt.timeIntervalSinceReferenceDate)\n", file) }
        for (day, tokens) in official ?? [:] { fputs("official\t\(day)\t\(tokens.new)\t\(tokens.cached)\n", file) }
        for (id, cursor) in files {
            // Times use Date's own reference date, because converting to 1970 loses precision. Keys come from logs; one containing a separator is dropped, which at worst counts one request twice
            let key = cursor.key.flatMap { key in key.utf8.contains { $0 == 0 || $0 == 9 || $0 == 10 } ? nil : key } ?? ""
            fputs("log\t\(id)\t\(cursor.offset)\t\(cursor.modified.timeIntervalSinceReferenceDate)\t\(cursor.at.map { "\($0.timeIntervalSinceReferenceDate)" } ?? "")\t\(cursor.tokens.new)\t\(cursor.tokens.cached)\t\(key)\n", file)
        }
        fputs("end\n", file)
        let failed = ferror(file) != 0
        guard fclose(file) == 0, !failed, rename(temp, path) == 0 else { unlink(temp); return false }
        return true
    }
}

// MARK: 各家日志

let tokenLogs = [
    TokenLog(provider: .claude, marker: "\"usage\":{", files: { jsonLogs([Paths.home + "/.claude/projects"] + Settings.addedHomes(.claude).map { $0 + "/projects" }) }, parse: claudeTokens),
    TokenLog(provider: .codex, marker: "\"token_count\"", files: { jsonLogs([Paths.home + "/.codex/sessions"] + Settings.addedHomes(.codex).map { $0 + "/sessions" }) }, parse: codexTokens),
    TokenLog(provider: .kimi, marker: "\"usage.record\"", files: { jsonLogs([Paths.home + "/.kimi-code/sessions"]) }, parse: kimiTokens),
    TokenLog(provider: .kimi, marker: "\"StatusUpdate\"", files: { jsonLogs([Paths.home + "/.kimi/sessions"]) }, parse: oldKimiTokens),
    TokenLog(provider: .workBuddy, marker: "\"rawUsage\"", files: { jsonLogs([".workbuddy", ".workbuddy-ai", ".codebuddy"].map { Paths.home + "/\($0)/projects" }) }, parse: buddyTokens),
    TokenLog(provider: .cursor, marker: "Setting token details", files: { ["daemon.log", "daemon.log.1"].map { Paths.home + "/.grok/agent-host-daemon/" + $0 } }, parse: grokTokens),
]

/// 目录里所有的 .jsonl。用 fts 而不是 FileManager：上万个文件时后者会多占十几 MB 内存
func jsonLogs(_ roots: [String]) -> [String] {
    var paths: [String] = []
    for root in roots {
        guard let name = strdup(resolved(root)) else { continue }
        defer { free(name) }
        var arguments: [UnsafeMutablePointer<CChar>?] = [name, nil]
        guard let tree = fts_open(&arguments, FTS_PHYSICAL | FTS_NOSTAT | FTS_NOCHDIR, nil) else { continue }
        defer { fts_close(tree) }
        while let entry = fts_read(tree) {
            let length = Int(entry.pointee.fts_pathlen), kind = Int32(entry.pointee.fts_info)
            guard kind == FTS_F || kind == FTS_NSOK, length > 6, let path = entry.pointee.fts_path, strcmp(path + length - 6, ".jsonl") == 0 else { continue }
            paths.append(String(cString: path))
        }
    }
    return paths
}

private func count(_ value: Any?) -> Int { max(0, (value as? NSNumber)?.intValue ?? 0) }

/// 日志开头的 UTC 时间，精确到秒。几十万行用系统的解析器太慢
func logDate(_ text: String?) -> Date? {
    guard let prefix = text.map({ Array($0.utf8.prefix(19)) }), prefix.count == 19, prefix[10] == 84 else { return nil }
    func value(_ range: Range<Int>) -> Int32 { range.reduce(0) { $0 * 10 + Int32(prefix[$1]) - 48 } }
    var parts = tm()
    (parts.tm_year, parts.tm_mon, parts.tm_mday) = (value(0..<4) - 1900, value(5..<7) - 1, value(8..<10))
    (parts.tm_hour, parts.tm_min, parts.tm_sec) = (value(11..<13), value(14..<16), value(17..<19))
    return Date(timeIntervalSince1970: Double(timegm(&parts)))
}

/// 一条回复按内容块写成多行，每行都带用量
func claudeTokens(_ line: Data) -> TokenSample? {
    guard let root = json(line), root["type"] as? String == "assistant", let at = logDate(root["timestamp"] as? String),
          let message = root["message"] as? JSON, let id = message["id"] as? String, let usage = message["usage"] as? JSON else { return nil }
    return TokenSample(at: at, key: id, tokens: Tokens(new: count(usage["input_tokens"]) + count(usage["cache_creation_input_tokens"]) + count(usage["output_tokens"]),
                                                       cached: count(usage["cache_read_input_tokens"])))
}

/// 累计值没变的事件是重复通知
func codexTokens(_ line: Data) -> TokenSample? {
    guard let root = json(line), let at = logDate(root["timestamp"] as? String), let payload = root["payload"] as? JSON, payload["type"] as? String == "token_count",
          let info = payload["info"] as? JSON, let usage = info["last_token_usage"] as? JSON, let total = info["total_token_usage"] as? JSON else { return nil }
    let cached = count(usage["cached_input_tokens"])
    return TokenSample(at: at, key: String(count(total["total_tokens"])), tokens: Tokens(new: max(0, count(usage["input_tokens"]) - cached) + count(usage["output_tokens"]), cached: cached))
}

/// Kimi Code：每次请求一条。没有请求 ID，用时间和数字代替
func kimiTokens(_ line: Data) -> TokenSample? {
    guard let root = json(line), root["type"] as? String == "usage.record", let time = number(root["time"]), let usage = root["usage"] as? JSON else { return nil }
    let tokens = Tokens(new: count(usage["inputOther"]) + count(usage["inputCacheCreation"]) + count(usage["output"]), cached: count(usage["inputCacheRead"]))
    return TokenSample(at: Date(timeIntervalSince1970: time / 1000), key: "\(time)/\(tokens.new)/\(tokens.cached)", tokens: tokens)
}

/// 旧版 kimi-cli。子代理的用量在它自己的文件里，主文件里包了一层的副本不算
func oldKimiTokens(_ line: Data) -> TokenSample? {
    guard let root = json(line), let time = number(root["timestamp"]), let message = root["message"] as? JSON, message["type"] as? String == "StatusUpdate",
          let payload = message["payload"] as? JSON, let usage = payload["token_usage"] as? JSON else { return nil }
    return TokenSample(at: Date(timeIntervalSince1970: time), key: payload["message_id"] as? String ?? "\(time)",
                       tokens: Tokens(new: count(usage["input_other"]) + count(usage["input_cache_creation"]) + count(usage["output"]), cached: count(usage["input_cache_read"])))
}

/// WorkBuddy 和 CodeBuddy CLI：同一步可能写成回复和工具调用两行。输入已含缓存
func buddyTokens(_ line: Data) -> TokenSample? {
    guard let root = json(line), let time = number(root["timestamp"]), let data = root["providerData"] as? JSON, let usage = data["rawUsage"] as? JSON else { return nil }
    let step = (data["messageId"] as? String).flatMap { id in number(data["stepSeq"]).map { "\(id)/\(Int($0))" } }
    let cached = count(usage["prompt_cache_hit_tokens"])
    return TokenSample(at: Date(timeIntervalSince1970: time / 1000), key: step ?? root["id"] as? String ?? "\(time)",
                       tokens: Tokens(new: max(0, count(usage["prompt_tokens"]) - cached) + count(usage["completion_tokens"]), cached: cached))
}

/// Grok Bot 的运行日志，每次请求一行，不是 JSON
func grokTokens(_ line: Data) -> TokenSample? {
    let text = String(decoding: line, as: UTF8.self)
    func value(_ name: String) -> Int? {
        text.range(of: " " + name + ": ", options: .backwards).flatMap { Int(text[$0.upperBound...].prefix { $0.isASCII && $0.isNumber }) }
    }
    guard let at = logDate(text), let input = value("inputTokens"), let output = value("outputTokens") else { return nil }
    let cached = value("cacheReadTokens") ?? 0
    return TokenSample(at: at, key: "\(input)/\(output)/\(cached)", tokens: Tokens(new: max(0, input - cached) + output, cached: cached))
}

// MARK: 后台统计

/// Reads new log entries every 5 minutes and, when signed in to Cursor, its official records once an hour. Independent of quota queries; use `stats` only on the main thread
final class TokenCounter {
    private(set) var stats = TokenStats()
    private(set) var isEnabled = false
    private(set) var isScanning = false
    var onChange: () -> Void = {}

    private static let path = Paths.support + "/tokens.tsv"
    /// Format of the 0.4.0 trial builds, read once and then deleted
    private static let oldPath = Paths.support + "/tokens.json"
    private let queue = DispatchQueue(label: "quota.tokens", qos: .utility)
    private var saved = TokenStats()   // 只在 queue 上使用
    private var askedAt = Date.distantPast   // Last official query, including failed ones. Used only on queue
    private var timer: Timer?
    private var again = false          // 读取期间又收到请求，读完再来一次
    private let lock = NSLock()
    private var stopped = true
    private var isStopped: Bool {
        get { lock.withLock { stopped } }
        set { lock.withLock { stopped = newValue } }
    }

    func start() {
        guard !isEnabled else { return }
        isEnabled = true
        isStopped = false
        queue.async {
            if let stats = TokenStats(path: Self.path) { self.saved = stats } else if let data = FileManager.default.contents(atPath: Self.oldPath) {
                self.saved = autoreleasepool { try? JSONDecoder().decode(TokenStats.self, from: data) } ?? TokenStats()
                self.saved.mergeGrok()
                if self.saved.save(to: Self.path) { unlink(Self.oldPath) }
            }
            self.publish(self.saved)
        }
        let timer = Timer(timeInterval: 300, repeats: true) { [weak self] _ in self?.refresh() }
        timer.tolerance = 60
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        refresh()
    }

    /// 停止统计并删除已保存的数字
    func stop() {
        isEnabled = false
        isStopped = true
        timer?.invalidate()
        timer = nil
        queue.async {
            self.saved = TokenStats()
            unlink(Self.path)
            unlink(Self.oldPath)
            self.publish(self.saved)
        }
    }

    func refresh() {
        guard isEnabled else { return }
        if isScanning { again = true; return }
        isScanning = true
        queue.async {
            var stats = self.saved, lastSave = Date()
            // 首次要读几 GB，中途也保存，退出后可以接着读
            let changed = stats.scan(isCancelled: { self.isStopped }, progress: {
                self.publish($0)
                if -lastSave.timeIntervalSinceNow > 15 { self.save($0); lastSave = Date() }
            })
            if changed { self.save(stats) }
            let now = Date()
            if !self.isStopped, now.timeIntervalSince(max(self.askedAt, stats.officialAt ?? .distantPast)) >= 3600 {
                self.askedAt = now
                if stats.updateOfficial(now: now, fetch: CursorSource.usage) { self.save(stats) }
            }
            let days = self.saved.merged
            malloc_zone_pressure_relief(nil, 0)
            DispatchQueue.main.async {
                self.isScanning = false
                self.stats.days = days
                self.onChange()
                if self.again { self.again = false; self.refresh() }
            }
        }
    }

    private func save(_ stats: TokenStats) {
        guard !isStopped else { return }
        saved = stats
        stats.save(to: Self.path)
    }

    private func publish(_ stats: TokenStats) {
        let days = stats.merged
        DispatchQueue.main.async { self.stats.days = days; self.onChange() }
    }
}
