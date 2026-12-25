import XCTest
@testable import QuotaKite

/// 样本取自真实响应的结构，账户信息均已替换
final class ProviderTests: XCTestCase {
    override func setUp() { Language.current = .zh }

    private func parse(_ text: String) -> JSON { json(Data(text.utf8))! }
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    func testClaudePluginFile() {
        let reading = ClaudeSource.parseLive(Data(#"{"windows":[{"kind":"five_hour","percentUsed":12.5,"resetsAt":"2026-12-24T22:50:00.000Z"},{"kind":"seven_day","percentUsed":69},{"kind":"spend_limit","percentUsed":99}]}"#.utf8), at: now)
        XCTAssertEqual(reading?.windows.map(\.label), ["5 小时", "每周"])
        XCTAssertEqual(reading?.windows.map(\.used), [12.5, 69])
        XCTAssertEqual(reading?.windows[0].resetsAt, Date(timeIntervalSince1970: 1_798_152_600))
        XCTAssertNil(ClaudeSource.parseLive(Data("{\"windo".utf8), at: now), "写了一半的文件不能当作数据")
    }

    func testClaudeCacheBelongsToAccount() {
        let config = parse(#"{"oauthAccount":{"organizationType":"claude_team"},"cachedUsageUtilization":{"fetchedAtMs":1798000000000,"accountUuid":"user-1","utilization":{"five_hour":{"utilization":10,"resets_at":"2026-12-24T17:30:00.123456+00:00"},"seven_day":{"utilization":59,"resets_at":null},"seven_day_opus":null}}}"#)
        let reading = ClaudeSource.parseCache(config, accountID: "user-1_org-1")
        XCTAssertEqual(reading?.windows.map(\.used), [10, 59])
        XCTAssertEqual(reading?.plan, "Team")
        XCTAssertEqual(reading?.at, now)
        XCTAssertNil(ClaudeSource.parseCache(config, accountID: "user-2_org-1"), "换账户后不能沿用旧账户的缓存")
    }

    func testCodexLogUsesLastCodexLimit() {
        func line(_ time: String, _ id: String, _ used: Int) -> String {
            #"{"timestamp":"\#(time)","payload":{"type":"token_count","rate_limits":{"limit_id":"\#(id)","primary":{"used_percent":\#(used),"window_minutes":10080,"resets_at":1798483887},"secondary":null,"plan_type":"pro"}}}"#
        }
        let log = ["half a line", line("2026-12-24T10:00:00.1Z", "codex", 80), line("2026-12-24T11:00:00.1Z", "codex", 85), line("2026-12-24T12:00:00.1Z", "other_model", 3), #"{"timestamp":"x"}"#].joined(separator: "\n")
        let reading = CodexSource.lastReading(in: Data(log.utf8))
        XCTAssertEqual(reading?.windows, [Window(kind: .weekly, used: 85, resetsAt: Date(timeIntervalSince1970: 1798483887))])
        XCTAssertEqual(reading?.at, isoDate("2026-12-24T11:00:00Z"))
        XCTAssertNil(CodexSource.lastReading(in: Data("没有额度".utf8)))
    }

    func testCodexAppServer() {
        let reading = CodexSource.parse(parse(#"{"primary":{"usedPercent":40,"windowDurationMins":300,"resetsAt":1798483887},"secondary":{"usedPercent":85,"windowDurationMins":10080,"resetsAt":1798483887},"planType":"pro"}"#), at: now)
        XCTAssertEqual(reading?.windows.map(\.label), ["5 小时", "每周"])
        XCTAssertEqual(reading?.plan, "Pro")
    }

    func testCursorShowsWeeklyAndMonthly() {
        let period = parse(#"{"billingCycleStart":"1797800000000","billingCycleEnd":"1798404800000","planUsage":{"totalPercentUsed":70.4}}"#)
        let summary = parse(#"{"membershipType":"pro","billingCycleEnd":"2027-01-10T00:00:00.000Z","individualUsage":{"plan":{"totalPercentUsed":0}}}"#)
        let reading = CursorSource.parse(period: period, summary: summary, at: now)
        XCTAssertEqual(reading?.windows.map(\.label), ["每周", "每月"])
        XCTAssertEqual(reading?.windows.map(\.used), [70.4, 0])
        XCTAssertNil(CursorSource.parse(period: [:], summary: nil, at: now))
    }

    func testAntigravityConvertsRemainingToUsed() {
        let reading = AntigravitySource.parse(parse(#"{"command":{"data":{"groups":[{"name":"Gemini Models","buckets":[{"window":"5h","remaining_fraction":1,"reset_time":"2026-12-24T22:00:00Z"},{"window":"weekly","remaining_fraction":0.13}]},{"name":"Claude and GPT models","buckets":[{"window":"5h","remaining_fraction":0}]}]}}}"#), at: now)
        XCTAssertEqual(reading?.windows.map(\.label), ["Gemini 5 小时", "Gemini 每周", "Claude/GPT 5 小时"])
        XCTAssertEqual(reading!.windows.map { $0.used!.rounded() }, [0, 87, 100])
    }

    func testCopilot() {
        let free = CopilotSource.parse(parse(#"{"copilot_plan":"business","quota_reset_date_utc":"2027-01-01T00:00:00.000Z","quota_snapshots":{"premium_interactions":{"unlimited":true,"percent_remaining":100,"credits_used":50}}}"#), at: now)
        XCTAssertNil(free!.windows[0].used)
        XCTAssertEqual(free?.windows[0].unlimitedText, "不限量 · 已用 50 credits")
        let limited = CopilotSource.parse(parse(#"{"quota_snapshots":{"premium_interactions":{"unlimited":false,"percent_remaining":25.5}}}"#), at: now)
        XCTAssertEqual(limited?.windows[0].used, 74.5)
    }

    func testGitHubHosts() {
        let two = CopilotSource.parseHosts("ghe.corp.com:\n    users:\n        nope:\n    user: nope\ngithub.com:\n    git_protocol: ssh\n    users:\n        alice:\n            oauth_token: x\n        bob:\n    user: bob\n")
        XCTAssertEqual(two.users, ["alice", "bob"])
        XCTAssertEqual(two.active, "bob")
        XCTAssertEqual(CopilotSource.parseHosts("github.com:\n    oauth_token: x\n    user: solo\n").users, ["solo"])
        XCTAssertEqual(CopilotSource.parseHosts("").users, [])
    }
}
