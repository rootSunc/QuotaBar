import AppKit
import XCTest
@testable import QuotaKite

final class PanelDetailTests: XCTestCase {
    private let now = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 22, minute: 30, second: 15))!

    func testSwiftPackageLoadsEveryBundledIcon() {
        XCTAssertTrue(NSImage.quotaKiteLogo?.isValid == true)
        for provider in Provider.allCases {
            XCTAssertTrue(NSImage.providerIcon(provider)?.isValid == true, provider.rawValue)
        }
    }

    func testResetInLocalTimeAcrossNewYear() {
        let saved = Language.current
        defer { Language.current = saved }
        let reset = now.addingTimeInterval(25 * 3600 + 7 * 60)
        let window = Window(kind: .weekly, used: 67, resetsAt: reset)
        Language.current = .en
        XCTAssertEqual(window.resetTime(now), "1/1 23:37")
        XCTAssertEqual(window.resetDetail(now), "Weekly · Resets at 2027-01-01 23:37:15 (1d 1h 7m left)")
        XCTAssertEqual(window.resetText(reset.addingTimeInterval(-60)), "1m")
        XCTAssertEqual(window.resetText(reset.addingTimeInterval(-59)), "<1m")
        XCTAssertNil(window.resetDetail(reset))
        XCTAssertEqual(window.resetText(reset), "Refresh due")
        Language.current = .zh
        XCTAssertEqual(window.resetDetail(now), "每周 · 2027-01-01 23:37:15 重置（剩余 1 天 1 时 7 分）")
        XCTAssertEqual(window.resetText(reset.addingTimeInterval(-1)), "<1 分")
        XCTAssertEqual(window.resetText(reset), "待刷新")
    }

    func testNoClockForUnknownUnlimitedOrUnstartedQuota() {
        let later = now.addingTimeInterval(5 * 3600)
        for window in [Window(kind: .fiveHour, used: 25), Window(kind: .fiveHour, used: nil, resetsAt: later),
                       Window(kind: .fiveHour, used: 0, resetsAt: later)] {
            XCTAssertNil(window.resetTime(now))
            XCTAssertNil(window.resetDetail(now))
        }
    }

    func testChartUsesTheSelectedLocalDay() {
        var stats = TokenStats()
        stats.days["2026-12-18"] = ["claude": Tokens(new: 4, cached: 5)]
        stats.days["2026-12-30"] = ["claude": Tokens(new: 12, cached: 30), "codex": Tokens(new: 8, cached: 6)]
        stats.days["2026-12-31"] = ["codex": Tokens()]
        let days = TokenChart(stats, now: now).days
        XCTAssertEqual(days.count, 14)
        XCTAssertEqual(days[0].date, "2026-12-18")
        XCTAssertEqual(days[0].total.total, 9)
        XCTAssertTrue(days[1].amounts.isEmpty)
        XCTAssertEqual(days[12].total, Tokens(new: 20, cached: 36))
        XCTAssertEqual(days[12].amounts["codex"]?.total, 14)
        XCTAssertEqual(days[13].date, "2026-12-31")
        XCTAssertEqual(days[13].amounts["codex"], Tokens())
        XCTAssertNil(days[13].amounts["claude"])
    }

    func testChartHitAreasAndExit() {
        for width: CGFloat in [328, 340] {
            let step = TokenChart.step(width)
            XCTAssertNil(TokenChart.index(at: -1, width: width))
            XCTAssertEqual(TokenChart.index(at: 0, width: width), 0)
            XCTAssertEqual(TokenChart.index(at: step - 3, width: width), 0)
            XCTAssertEqual(TokenChart.index(at: step - 2, width: width), 1)
            XCTAssertEqual(TokenChart.index(at: width - 0.1, width: width), 13)
            XCTAssertNil(TokenChart.index(at: width, width: width))
        }
        let view = TokenView()
        view.hover(at: NSPoint(x: 18, y: 108))
        XCTAssertNil(view.hoveredDay)
        view.stats.days[TokenStats.day(now)] = ["codex": Tokens()]
        view.hover(at: NSPoint(x: 18, y: 108))
        XCTAssertEqual(view.hoveredDay, 0)
        view.hover(at: NSPoint(x: 343, y: 167))
        XCTAssertEqual(view.hoveredDay, 13)
        view.hover(at: NSPoint(x: 343, y: 170))
        XCTAssertNil(view.hoveredDay)
        view.hover(at: NSPoint(x: 20, y: 120))
        view.hover(at: nil)
        XCTAssertNil(view.hoveredDay)
    }
}
