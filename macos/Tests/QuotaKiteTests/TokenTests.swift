import XCTest
@testable import QuotaKite

final class TokenTests: XCTestCase {
    private var folder = ""
    private var now: Date { isoDate("2026-12-25T12:00:00Z")! }

    override func setUpWithError() throws {
        folder = NSTemporaryDirectory() + "quotakite-" + UUID().uuidString
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
    }
    override func tearDown() { try? FileManager.default.removeItem(atPath: folder) }

    func testPreviousCacheHeader() throws {
        write("old.tsv", "quotabar-tokens 1\nday\t2026-12-25\tcodex\t8\t3\nend\n")
        let stats = try XCTUnwrap(TokenStats(path: folder + "/old.tsv"))
        XCTAssertEqual(stats.days["2026-12-25"]?["codex"]?.total, 11)
    }

    private func write(_ name: String, _ text: String, append: Bool = false) {
        let path = folder + "/" + name
        if append, let file = FileHandle(forWritingAtPath: path) { file.seekToEndOfFile(); file.write(Data(text.utf8)); try? file.close() }
        else { try? text.write(toFile: path, atomically: false, encoding: .utf8) }
        try? FileManager.default.setAttributes([.modificationDate: now], ofItemAtPath: path)
    }
    private func log(_ provider: Provider, _ marker: String, _ names: [String], _ parse: @escaping (Data) -> TokenSample?) -> [TokenLog] {
        [TokenLog(provider: provider, marker: marker, files: { [folder] in names.map { folder + "/" + $0 } }, parse: parse)]
    }
    private func claude(_ names: String...) -> [TokenLog] { log(.claude, "\"usage\":{", names, claudeTokens) }
    private func reply(_ id: String, _ output: Int, at: String = "2026-12-25T10:00:00.123Z") -> String {
        #"{"type":"assistant","timestamp":"\#(at)","message":{"id":"\#(id)","usage":{"input_tokens":1,"cache_creation_input_tokens":10,"cache_read_input_tokens":500,"output_tokens":\#(output)}}}"# + "\n"
    }

    func testRepeatedLinesCountOnce() {
        write("a", reply("m1", 5) + #"{"type":"user","message":{}}"# + "\n" + reply("m1", 5) + reply("m1", 9) + reply("m2", 1))
        var stats = TokenStats()
        XCTAssertTrue(stats.scan(claude("a"), now: now))
        XCTAssertEqual(stats.total(.claude, days: 1, now: now), Tokens(new: 20 + 12, cached: 1000))
        XCTAssertFalse(stats.scan(claude("a"), now: now), "没有新内容")
    }

    func testReadsOnlyWhatIsNew() throws {
        write("a", reply("m1", 5) + reply("m2", 1).dropLast(20))
        var stats = TokenStats()
        _ = stats.scan(claude("a"), now: now)
        XCTAssertEqual(stats.total(days: 1, now: now).new, 16, "没写完的行留到下次")
        XCTAssertTrue(stats.save(to: folder + "/tokens.tsv"))
        stats = try XCTUnwrap(TokenStats(path: folder + "/tokens.tsv"))   // Restart
        write("a", String(reply("m2", 1).suffix(20)) + reply("m2", 4), append: true)
        _ = stats.scan(claude("a"), now: now)
        XCTAssertEqual(stats.total(days: 1, now: now).new, 16 + 15)
        try FileManager.default.moveItem(atPath: folder + "/a", toPath: folder + "/b")
        XCTAssertFalse(stats.scan(claude("a", "b"), now: now), "改名后不重复计算")
        write("b", reply("m2", 4))
        _ = stats.scan(claude("b"), now: now)
        XCTAssertEqual(stats.total(days: 1, now: now).new, 31, "文件被截短后，已计入的不再算")
    }

    func testSavedFile() throws {
        let path = folder + "/new/tokens.tsv"
        XCTAssertNil(TokenStats(path: path))
        var stats = TokenStats()
        stats.days = ["2026-12-25": ["claude": Tokens(new: 7, cached: 8), "codex": Tokens(new: 1, cached: 0)]]
        stats.files = ["42": .init(offset: 99, modified: now, at: now.addingTimeInterval(0.123), key: "msg 1", tokens: Tokens(new: 3, cached: 4)),
                       "43": .init(offset: 5, modified: now), "44": .init(offset: 6, modified: now, key: "a\tb\n")]
        stats.official = ["2026-12-24": Tokens(new: 5, cached: 6), "2026-12-25": Tokens(new: 9, cached: 10)]
        stats.officialAt = now.addingTimeInterval(0.123)
        XCTAssertTrue(stats.save(to: path))
        let copy = try XCTUnwrap(TokenStats(path: path)), first = try XCTUnwrap(copy.files["42"])
        XCTAssertEqual(copy.days, stats.days)
        XCTAssertEqual(copy.official, stats.official)
        XCTAssertEqual(copy.officialAt, stats.officialAt)
        XCTAssertEqual(copy.merged, stats.merged)
        XCTAssertEqual([first.offset, copy.files["43"]?.offset, copy.files["44"]?.offset], [99, 5, 6])
        XCTAssertEqual([first.modified, first.at], [now, now.addingTimeInterval(0.123)])
        XCTAssertEqual(first.key, "msg 1")
        XCTAssertEqual(first.tokens, Tokens(new: 3, cached: 4))
        XCTAssertNil(copy.files["43"]?.at)
        XCTAssertNil(copy.files["44"]?.key, "Keys with separators aren't saved")
        XCTAssertEqual(try FileManager.default.attributesOfItem(atPath: path)[.posixPermissions] as? Int, 0o600)

        let text = try String(contentsOfFile: path, encoding: .utf8)
        for bad in ["", "{}", String(text.dropLast(4)), text.replacingOccurrences(of: "\t99\t", with: "\tx\t")] {
            try bad.write(toFile: path, atomically: true, encoding: .utf8)
            XCTAssertNil(TokenStats(path: path), "Incomplete files are rejected")
        }
    }

    func testDaysAndRange() {
        write("a", reply("m0", 100, at: "2026-11-01T10:00:00Z") + reply("m1", 5, at: "2026-12-20T10:00:00Z") + reply("m2", 1))
        var stats = TokenStats()
        _ = stats.scan(claude("a"), now: now)
        XCTAssertEqual([1, 5, 7, 30].map { stats.total(days: $0, now: now).new }, [12, 12, 28, 28])
        XCTAssertEqual(stats.days.count, 2, "超过 30 天的忽略")
        XCTAssertEqual(stats.firstDay(.claude), TokenStats.day(isoDate("2026-12-20T10:00:00Z")!))
    }

    func testLongLinesAndSmallChunks() {
        write("a", reply("m1", 5) + "\"usage\":{" + String(repeating: "x", count: 5000) + "\n" + reply("m2", 1))
        var lines: [Int] = []
        let size = UInt64((try? Data(contentsOf: URL(fileURLWithPath: folder + "/a")))?.count ?? 0)
        XCTAssertEqual(readLines(folder + "/a", from: 0, containing: "\"usage\":{", chunk: 64, longest: 1000) { lines.append($0.count) }, size)
        XCTAssertEqual(lines, [reply("m1", 5).count - 1, reply("m2", 1).count - 1], "超长的行跳过，前后的行不受影响")
    }

    func testCancelStops() {
        write("a", reply("m1", 5))
        var stats = TokenStats()
        XCTAssertFalse(stats.scan(claude("a"), now: now, isCancelled: { true }))
        XCTAssertTrue(stats.days.isEmpty)
    }

    func testCodex() {
        func event(_ total: Int) -> String {
            #"{"timestamp":"2026-12-25T10:00:00Z","type":"event_msg","payload":{"type":"token_count","info":{"total_token_usage":{"total_tokens":\#(total)},"last_token_usage":{"input_tokens":100,"cached_input_tokens":80,"output_tokens":7,"reasoning_output_tokens":3,"total_tokens":107}}}}"# + "\n"
        }
        write("a", event(107) + event(107) + event(214) + #"{"timestamp":"2026-12-25T10:00:00Z","payload":{"type":"token_count","info":null}}"# + "\n")
        var stats = TokenStats()
        _ = stats.scan(log(.codex, "\"token_count\"", ["a"], codexTokens), now: now)
        XCTAssertEqual(stats.total(.codex, days: 1, now: now), Tokens(new: 54, cached: 160))
    }

    func testGrok() {
        let line = #"2026-12-25T10:16:57.439Z DEBUG Setting token details for client token ring meta={loop: "local_loop", model: "grok-4.7", usedTokens: 160125, maxTokens: 256000, inputTokens: 158844, outputTokens: 1281, cacheReadTokens: 149632, cacheWriteTokens: 0}"#
        XCTAssertEqual(grokTokens(Data(line.utf8))?.tokens, Tokens(new: 158844 - 149632 + 1281, cached: 149632))
        XCTAssertNil(grokTokens(Data("2026-12-25T10:16:57Z Setting token details".utf8)))
    }

    func testKimiAndBuddy() {
        write("a", #"{"type":"usage.record","model":"m","usage":{"inputOther":1200,"output":300,"inputCacheRead":8000,"inputCacheCreation":10},"usageScope":"turn","time":1798192800000}"# + "\n")
        write("b", #"{"timestamp":1798192800.42,"message":{"type":"StatusUpdate","payload":{"token_usage":{"input_other":5,"output":2,"input_cache_read":7,"input_cache_creation":1},"message_id":"x"}}}"# + "\n"
            + #"{"timestamp":1798192801,"message":{"type":"StatusUpdate","payload":{"token_usage":null}}}"# + "\n"
            + #"{"timestamp":1798192802,"message":{"type":"SubagentEvent","payload":{"event":{"type":"StatusUpdate","payload":{"token_usage":{"input_other":5}}}}}}"# + "\n")
        func buddy(_ id: String, _ type: String, _ step: Int) -> String {
            #"{"id":"\#(id)","timestamp":1798192800000,"type":"\#(type)","providerData":{"messageId":"m1","stepSeq":\#(step),"rawUsage":{"prompt_tokens":1200,"completion_tokens":34,"prompt_cache_hit_tokens":1000}}}"# + "\n"
        }
        write("c", buddy("1", "message", 1) + buddy("2", "function_call", 1) + buddy("3", "function_call", 2))
        var stats = TokenStats()
        _ = stats.scan(log(.kimi, "\"usage.record\"", ["a"], kimiTokens) + log(.kimi, "\"StatusUpdate\"", ["b"], oldKimiTokens) + log(.workBuddy, "\"rawUsage\"", ["c"], buddyTokens), now: now)
        XCTAssertEqual(stats.total(.kimi, days: 1, now: now), Tokens(new: 1510 + 8, cached: 8007))
        XCTAssertEqual(stats.total(.workBuddy, days: 1, now: now), Tokens(new: 468, cached: 2000), "同一步的两行只算一次")
    }

    func testOfficialUsage() {
        func event(_ time: Int, _ input: Int) -> String { #"{"timestamp":"\#(time)","tokenUsage":{"inputTokens":\#(input),"outputTokens":2,"cacheWriteTokens":3,"cacheReadTokens":1000}}"# }
        let today = Int(now.timeIntervalSince1970) * 1000
        var days: [String: Tokens] = [:]
        let page = json(Data("{\"totalUsageEventsCount\":4,\"usageEventsDisplay\":[\(event(today, 5)),\(event(today, 10)),\(event(today - 86_400_000, 5)),{\"timestamp\":\"1\"}]}".utf8))!
        XCTAssertEqual(CursorSource.add(page, to: &days), 4)
        let day = TokenStats.day(now), before = TokenStats.day(back: 1, now: now)
        XCTAssertEqual(days, [day: Tokens(new: 25, cached: 2000), before: Tokens(new: 10, cached: 1000)])

        var stats = TokenStats()
        stats.days = [day: ["cursor": Tokens(new: 30, cached: 5000)], before: ["cursor": Tokens(new: 1, cached: 1), "codex": Tokens(new: 7, cached: 0)]]
        XCTAssertTrue(stats.updateOfficial(now: now) { _ in days })
        XCTAssertEqual(stats.merged, [day: ["cursor": Tokens(new: 30, cached: 5000)], before: ["cursor": Tokens(new: 10, cached: 1000), "codex": Tokens(new: 7, cached: 0)]], "Each day uses the larger one")
        XCTAssertFalse(stats.updateOfficial(now: now) { _ in nil })
        XCTAssertEqual(stats.official, days, "A failed query keeps the old values")
        XCTAssertTrue(stats.updateOfficial(now: now) { since in XCTAssertEqual(TokenStats.day(since), before); return [day: Tokens(new: 1, cached: 0)] })
        XCTAssertEqual(stats.official, [day: Tokens(new: 1, cached: 0)], "Days read again use the new values")
    }

    func testGrokMovesIntoCursor() {
        var stats = TokenStats()
        stats.days = ["2026-12-25": ["grok": Tokens(new: 3, cached: 1), "cursor": Tokens(new: 2, cached: 0)], "2026-12-24": ["codex": Tokens(new: 1, cached: 0)]]
        stats.mergeGrok()
        XCTAssertEqual(stats.days, ["2026-12-25": ["cursor": Tokens(new: 5, cached: 1)], "2026-12-24": ["codex": Tokens(new: 1, cached: 0)]])
    }

    func testFindsLogs() throws {
        try FileManager.default.createDirectory(atPath: folder + "/real/p/s/subagents", withIntermediateDirectories: true)
        for name in ["real/p/a.jsonl", "real/p/s/subagents/b.jsonl", "real/p/c.jsonl.zst", "real/p/d.json"] { write(name, "") }
        try FileManager.default.createSymbolicLink(atPath: folder + "/link", withDestinationPath: folder + "/real")
        XCTAssertEqual(jsonLogs([folder + "/link", folder + "/missing"]).map { ($0 as NSString).lastPathComponent }.sorted(), ["a.jsonl", "b.jsonl"])
    }

    func testLogDate() {
        for text in ["2026-12-25T10:16:57.439Z", "2028-02-29T23:59:59Z"] { XCTAssertEqual(logDate(text), isoDate(text)) }
        XCTAssertNil(logDate("[agent-host-daemon] sign-in took 21ms"))
        XCTAssertNil(logDate(nil))
    }

    func testPanelButtons() {
        func click(_ view: PanelView, _ x: CGFloat, _ y: CGFloat) {
            view.frame = NSRect(x: 0, y: 0, width: PanelView.width, height: view.contentHeight)
            let point = view.convert(NSPoint(x: x, y: y), to: nil)
            view.mouseDown(with: NSEvent.mouseEvent(with: .leftMouseDown, location: point, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!)
        }
        let previous = Language.current
        defer { Language.current = previous }
        let quotas = QuotaView()
        for language in Language.allCases {
            Language.current = language
            var opened = 0, refreshed = 0
            quotas.onTokens = { opened += 1 }
            quotas.onRefresh = { refreshed += 1 }
            quotas.showsTokens = true
            let hint = quotas.view(quotas, stringForToolTip: 0, point: NSPoint(x: 281, y: 23), userData: nil)
            XCTAssertEqual(hint, language == .zh ? "查看 Token 用量" : "View token usage")
            click(quotas, 281, 23)
            click(quotas, 270, 23)
            XCTAssertEqual(opened, 2, "The chart and its padding both open token usage")
            click(quotas, 260, 23)
            click(quotas, 308, 23)
            XCTAssertEqual([opened, refreshed], [2, 1], "The legend and refresh action stay separate")
            quotas.showsTokens = false
            click(quotas, 281, 23)
            click(quotas, 270, 23)
            XCTAssertEqual(opened, 2, "Disabling counting removes the entire hit target")
        }
        var back = 0
        let tokens = TokenView()
        tokens.onBack = { back += 1 }
        click(tokens, 20, 23)
        XCTAssertEqual(back, 1)
    }

    func testShortNumbers() {
        XCTAssertEqual([0, 950, 1200, 12_345, 999_600, 6_700_000, 30_100_000, 1_234_000_000].map(short), ["0", "950", "1.2K", "12K", "1.0M", "6.7M", "30M", "1.2B"])
    }
}
