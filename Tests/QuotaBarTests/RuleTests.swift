import XCTest
@testable import QuotaBar

final class RuleTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    private func row(_ provider: Provider, _ windows: [Window], inMenuBar: Bool = true) -> Row {
        Row(account: Account(provider: provider, id: "x", label: "", home: nil, isCurrent: inMenuBar), name: "", inMenuBar: inMenuBar, reading: Reading(windows: windows, at: now))
    }

    func testTightestSkipsIdleUnlimitedAndExpired() {
        let later = now.addingTimeInterval(60)
        let rows = [
            row(.claude, [Window(label: "5 小时", used: 40, resetsAt: later), Window(label: "每周", used: 65)]),
            row(.codex, [Window(label: "每周", used: 100, resetsAt: now)]),
            row(.cursor, [Window(label: "每周", used: 99, resetsAt: later)], inMenuBar: false),
            row(.copilot, [Window(label: "每月", used: nil)]),
        ]
        XCTAssertEqual(tightest(rows, now: now)?.provider, .claude)
        XCTAssertEqual(tightest(rows, now: now)?.used, 65)
        XCTAssertNil(tightest([rows[1], rows[3]], now: now))
    }

    func testQueryTiming() {
        func delay(_ age: TimeInterval, _ trigger: Trigger, current: Bool = true, gap: TimeInterval? = 60, expired: Bool = false) -> TimeInterval? {
            delayUntilQuery(age: age, hasExpiredWindow: expired, isCurrent: current, eventGap: gap, maxAge: 900, trigger: trigger)
        }
        XCTAssertEqual(delay(20, .event), 40, "间隔没到要推迟，不能丢")
        XCTAssertEqual(delay(61, .event), 0)
        XCTAssertNil(delay(999, .event, gap: nil), "Claude 和 Codex 的变化本身就是数据")
        XCTAssertNil(delay(999, .event, current: false))
        XCTAssertNil(delay(800, .timer))
        XCTAssertEqual(delay(901, .timer), 0)
        XCTAssertEqual(delay(100, .timer, expired: true), 0, "额度重置后尽快更新")
        XCTAssertEqual(delay(61, .open), 0)
        XCTAssertNil(delay(3600, .timer, current: false), "闲置账户 6 小时查一次")
        XCTAssertEqual(delay(6 * 3600, .timer, current: false), 0)
        XCTAssertEqual(delay(.infinity, .timer, current: false), 0)
        XCTAssertNil(delay(5, .manual))
        XCTAssertEqual(delay(30, .manual, current: false), 0)
    }

    func testDatesAndLabels() {
        XCTAssertEqual(isoDate("2026-12-24T17:30:00.123456+00:00"), isoDate("2026-12-24T17:30:00Z"))
        XCTAssertNil(isoDate(nil))
        XCTAssertEqual([18000, 604800, 2_592_000, 0].map { windowLabel(seconds: $0) }, ["5 小时", "每周", "每月", "额度"])
        XCTAssertEqual(countdown(now.addingTimeInterval(90000), now: now), "1 天 1 时")
        XCTAssertEqual(countdown(now, now: now), "已重置")
        XCTAssertEqual(ago(now.addingTimeInterval(-7200), now: now), "2 小时前")
    }

    func testLoginScriptQuotesPaths() {
        XCTAssertEqual(AccountSetup.quote("/a b/it's"), #"'/a b/it'\''s'"#)
        XCTAssertEqual(AccountSetup.script(.codex, tool: "/bin/codex", home: "/x y"), "CODEX_HOME='/x y' '/bin/codex' login")
    }

    func testSubprocess() {
        XCTAssertEqual(Tool.run("/bin/cat", [], input: "hi", timeout: 5)?.output, Data("hi".utf8))
        let start = Date()
        XCTAssertNotEqual(Tool.run("/bin/sleep", ["20"], timeout: 0.5)?.status, 0)
        XCTAssertLessThan(-start.timeIntervalSinceNow, 5, "超时的子进程要被结束")
        XCTAssertNil(Tool.run("/nonexistent", [], timeout: 1))
    }
}
