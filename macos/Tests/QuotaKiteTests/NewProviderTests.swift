import SQLite3
import XCTest
@testable import QuotaKite

/// 样本按各服务公开资料里的返回结构编写，没有用真实账户核对过
final class MoreProviderTests: XCTestCase {
    private func parse(_ text: String) -> JSON { json(Data(text.utf8))! }
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    func testGrok() {
        let billing = GrokSource.parse(billing: parse(#"{"config":{"creditUsagePercent":42.5,"currentPeriod":{"start":"2026-12-20T00:00:00Z","end":"2026-12-27T00:00:00Z"}}}"#), at: now)
        XCTAssertEqual(billing?.windows, [Window(kind: .weekly, used: 42.5, resetsAt: isoDate("2026-12-27T00:00:00Z"))])
        XCTAssertNil(GrokSource.parse(billing: parse(#"{"config":{"currentPeriod":{"start":"2026-12-20T00:00:00Z","end":"2026-12-27T00:00:00Z"}}}"#), at: now), "没有百分比时用量未知，不能显示 0%")
        let command = GrokSource.parse(command: parse(#"{"status":"ok","plan":"Super","period":"weekly","usedPercent":68.31,"partialFailure":null}"#), at: now)
        XCTAssertEqual(command?.windows, [Window(kind: .weekly, used: 68.31)])
        XCTAssertEqual(command?.plan, "Super")
        XCTAssertNil(GrokSource.parse(command: parse(#"{"status":"ok","usedPercent":1,"partialFailure":"stale"}"#), at: now))
        XCTAssertNil(GrokSource.parse(command: parse(#"{"status":"modelEndpoint"}"#), at: now))
        let login = GrokSource.login(parse(#"{"https://accounts.x.ai/sign-in":{"key":"old"},"https://auth.x.ai::id":{"key":"new"}}"#))
        XCTAssertEqual(login?["key"] as? String, "new")
    }

    func testCodeBuddy() {
        let reading = WorkBuddySource.parse(parse(#"{"code":0,"data":{"SubscriptionPackageName":"体验版","Packages":[{"CycleTotalCapacity":"500","CycleRemainCapacity":"450","CycleUsedCapacity":"50"},{"CycleTotalCapacity":"500","CycleRemainCapacity":"300"}]}}"#), at: now)
        XCTAssertEqual(reading?.windows, [Window(kind: .other, used: 25)])
        XCTAssertEqual(reading?.plan, "体验版")
        XCTAssertNil(WorkBuddySource.parse(parse(#"{"code":0,"data":{"Packages":[]}}"#), at: now), "没有资源包时用量未知")
        XCTAssertNil(WorkBuddySource.user(parse(#"{"account":{"uid":""}}"#)))
    }

    func testSavedKeys() throws {
        let id = KeyStore.id("sk-test-12345", host: "api.z.ai"), account = Account(provider: .glm, id: id, label: "GLM", home: nil, isCurrent: true)
        XCTAssertFalse(id.contains("sk-test"), "ID 不含密钥")
        XCTAssertTrue(KeyStore.owns(account))
        XCTAssertEqual(KeyStore.host(account), "api.z.ai")
        XCTAssertFalse(KeyStore.isValid("short"))
        XCTAssertFalse(KeyStore.isValid("has space in it"))
        XCTAssertFalse(KeyStore.isValid("quote\"injected"))
        var settings = Settings()
        settings.keys = [.init(provider: .glm, id: id, label: "GLM")]
        let copy = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(KeyStore.accounts(.glm, copy), [account])
        XCTAssertTrue(KeyStore.accounts(.kimi, copy).isEmpty)
    }

    func testKimi() {
        let ratios = KimiSource.parse(parse(#"{"usages":{"limit_5h":{"used_ratio":0.625},"limit_7d":{"used_ratio":0.125,"reset_time":"2026-12-28T00:00:00Z"},"limit_month_total":{"used_ratio":0.5}}}"#), at: now)
        XCTAssertEqual(ratios?.windows.map(\.kind), [.fiveHour, .weekly, .monthly])
        XCTAssertEqual(ratios?.windows.map(\.used), [62.5, 12.5, 50])
        let counts = KimiSource.parse(parse(#"{"usage":{"limit":"100","used":"25"},"limits":[{"window":{"duration":300,"timeUnit":"TIME_UNIT_MINUTE"},"detail":{"limit":"200","remaining":"50"}}]}"#), at: now)
        XCTAssertEqual(counts?.windows.map(\.used), [75, 25])
        XCTAssertNil(KimiSource.parse([:], at: now))
    }

    func testOpenCodeGo() {
        let reading = OpenCodeGoSource.parse(parse(#"{"usage":{"rolling":{"percent":0.5,"resetsAt":"2026-12-25T05:00:00.000Z"},"monthly":{"percent":80}}}"#), at: now)
        XCTAssertEqual(reading?.windows.map(\.kind), [.fiveHour, .monthly])
        XCTAssertEqual(reading?.windows.map(\.used), [0.5, 80], "单位已经是百分比")
        XCTAssertEqual(OpenCode.secret(["type": "api", "key": "k"]), "k")
        XCTAssertEqual(OpenCode.secret(["type": "oauth", "access": "a", "expires": 1_798_000_001_000], now: now), "a")
        XCTAssertNil(OpenCode.secret(["type": "oauth", "access": "a", "expires": 1_797_999_999_000], now: now))
    }

    func testGLM() {
        let reading = GLMSource.parse(parse(#"{"code":200,"success":true,"data":{"level":"lite","limits":[{"type":"TOKENS_LIMIT","unit":3,"number":5,"percentage":25,"nextResetTime":1798010000000},{"type":"CREDIT_LIMIT","unit":6,"number":1,"usage":10000,"currentValue":1050,"percentage":10},{"type":"TIME_LIMIT","unit":5,"number":1,"usage":1000,"currentValue":224,"percentage":22},{"type":"NEW","unit":1,"number":1,"percentage":1}]}}"#), at: now)
        XCTAssertEqual(reading?.windows.map(\.kind), [.fiveHour, .weekly, .monthly])
        XCTAssertEqual(reading!.windows.map { ($0.used! * 10).rounded() }, [250, 105, 224])
        XCTAssertEqual(reading?.windows.map(\.group), [nil, nil, "MCP"])
        XCTAssertEqual(reading?.windows[0].resetsAt, Date(timeIntervalSince1970: 1_798_010_000))
        XCTAssertEqual(reading?.plan, "Lite")
    }

    func testGLMKeyOnlyFromOfficialHosts() {
        func login(_ url: String) -> GLMSource.Login? { GLMSource.claude(["env": ["ANTHROPIC_BASE_URL": url, "ANTHROPIC_AUTH_TOKEN": "k"]]) }
        XCTAssertEqual(login("https://api.z.ai/api/anthropic")?.host, "api.z.ai")
        XCTAssertEqual(login("https://open.bigmodel.cn/api/anthropic")?.host, "open.bigmodel.cn")
        XCTAssertNil(login("https://api.z.ai.example.com/api"))
        XCTAssertNil(login("http://api.z.ai/api/anthropic"))
        XCTAssertNil(GLMSource.claude(["env": ["ANTHROPIC_AUTH_TOKEN": "k"]]), "没改地址的是 Anthropic 的密钥")
        XCTAssertFalse(GLMSource.id(.init(key: "secret", host: "", label: "")).contains("secret"))
    }

    func testAmp() {
        let tier = AmpSource.parse("Signed in as me@example.com\nAmp Megawatt Tier: agent usage $15 of $20 remaining (75%), orb usage 750h of 1,500h a1.small orb hours remaining (50%) - period 2026-12-13 to 2027-01-13, resets upon renewal in 19 days\n", at: now)
        XCTAssertEqual(tier?.windows, [Window(kind: .monthly, used: 25, resetsAt: isoDate("2027-01-13T00:00:00Z")), Window(kind: .monthly, group: "Orb", used: 50, resetsAt: isoDate("2027-01-13T00:00:00Z"))])
        XCTAssertEqual(tier?.plan, "Megawatt")
        XCTAssertEqual(AmpSource.parse("\u{1B}[1m**Amp Free:**\u{1B}[0m $6/$10 remaining (replenishes +$0.5/hour)", at: now)!.windows[0].used!, 40, accuracy: 0.001)
        XCTAssertEqual(AmpSource.parse("Amp Free: 61% remaining today (resets daily)", at: now)?.windows, [Window(kind: .daily, group: "Free", used: 39)])
        XCTAssertNil(AmpSource.parse("Signed in as me@example.com\nIndividual credits: $12 remaining", at: now))
    }

    func testKiro() {
        func used(_ extra: String) -> Double? {
            KiroSource.parse(parse(#"{"nextDateReset":1.7988E9,"subscriptionInfo":{"subscriptionTitle":"KIRO POWER"},"usageBreakdownList":[{"resourceType":"CREDIT","usageLimitWithPrecision":1000.0,\#(extra)}]}"#), at: now)?.windows[0].used
        }
        XCTAssertEqual(used(#""currentUsageWithPrecision":250.0"#), 25)
        XCTAssertEqual(used(#""currentUsageWithPrecision":1300.5,"currentOveragesWithPrecision":300.5"#), 100, "超额部分不算在套餐里")
        XCTAssertEqual(used(#""currentUsageWithPrecision":600.0,"bonuses":[{"usageLimit":500}]"#), 40)
        XCTAssertEqual(KiroSource.endpoint(nil), "https://codewhisperer.us-east-1.amazonaws.com/")
        XCTAssertEqual(KiroSource.endpoint("arn:aws:codewhisperer:eu-central-1:1:profile/x"), "https://q.eu-central-1.amazonaws.com/")
        XCTAssertNil(KiroSource.endpoint("arn:aws:codewhisperer:evil.com/:1:profile/x"))
    }

    func testWindsurf() {
        let quota = WindsurfSource.parse(parse(#"{"planName":"Pro","quotaUsage":{"dailyRemainingPercent":9,"weeklyRemainingPercent":54,"dailyResetAtUnix":1798080000}}"#), at: now)
        XCTAssertEqual(quota?.windows, [Window(kind: .daily, used: 91, resetsAt: Date(timeIntervalSince1970: 1_798_080_000)), Window(kind: .weekly, used: 46)])
        let counts = WindsurfSource.parse(parse(#"{"endTimestamp":1798500000000,"usage":{"messages":500,"usedMessages":125,"flowActions":0}}"#), at: now)
        XCTAssertEqual(counts?.windows, [Window(kind: .monthly, group: "Chat", used: 25, resetsAt: Date(timeIntervalSince1970: 1_798_500_000))])
        XCTAssertNil(WindsurfSource.parse(parse(#"{"planName":"Free"}"#), at: now))
    }

    func testSQLite() {
        let path = NSTemporaryDirectory() + UUID().uuidString + ".db"
        defer { try? FileManager.default.removeItem(atPath: path) }
        var database: OpaquePointer?
        sqlite3_open(path, &database)
        sqlite3_exec(database, "CREATE TABLE t(v BLOB); INSERT INTO t VALUES ('{\"a\":1}');", nil, nil, nil)
        sqlite3_close(database)
        XCTAssertEqual(SQLite.values(path, "SELECT v FROM t"), [Data(#"{"a":1}"#.utf8)])
        XCTAssertEqual(SQLite.values(path, "SELECT v FROM t WHERE 0"), [])
        XCTAssertNil(SQLite.values(path, "SELECT v FROM missing"))
        XCTAssertNil(SQLite.values(path + "x", "SELECT 1"))
    }

    func testDailyWindow() {
        XCTAssertEqual(windowKind(seconds: 86400), .daily)
        XCTAssertTrue(Window(kind: .daily, used: 10, resetsAt: now.addingTimeInterval(3 * 3600)).isEnding(now))
        XCTAssertFalse(Window(kind: .daily, used: 10, resetsAt: now.addingTimeInterval(5 * 3600)).isEnding(now))
        XCTAssertTrue(Provider.allCases.allSatisfy { sources[$0] != nil })
    }
}
