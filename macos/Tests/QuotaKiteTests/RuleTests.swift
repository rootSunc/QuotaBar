import XCTest
@testable import QuotaKite

final class RuleTests: XCTestCase {
    override func setUp() { Language.current = .zh }

    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    func testStorageNamePreservesOnlyRecognizedSettings() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
        defer { try? FileManager.default.removeItem(atPath: root) }
        let old = root + "/QuotaBar/settings.json"
        XCTAssertEqual(Paths.storageName(in: root), "QuotaKite")
        writePrivate(Data("{}".utf8), to: old)
        XCTAssertEqual(Paths.storageName(in: root), "QuotaKite")
        writePrivate(Data(#"{"names":{},"hidden":[],"menuBar":{},"cursor":[],"seen":{}}"#.utf8), to: old)
        XCTAssertEqual(Paths.storageName(in: root), "QuotaBar")
        writePrivate(Data("{}".utf8), to: root + "/QuotaKite/settings.json")
        XCTAssertEqual(Paths.storageName(in: root), "QuotaKite")
    }

    private func row(_ provider: Provider, _ windows: [Window], inMenuBar: Bool = true) -> Row {
        Row(account: Account(provider: provider, id: "x", label: "", home: nil, isCurrent: inMenuBar), name: "", inMenuBar: inMenuBar, reading: Reading(windows: windows, at: now))
    }

    func testTightestSkipsIdleUnlimitedAndExpired() {
        let later = now.addingTimeInterval(60)
        let rows = [
            row(.claude, [Window(kind: .fiveHour, used: 40, resetsAt: later), Window(kind: .weekly, used: 65)]),
            row(.codex, [Window(kind: .weekly, used: 100, resetsAt: now)]),
            row(.cursor, [Window(kind: .weekly, used: 99, resetsAt: later)], inMenuBar: false),
            row(.copilot, [Window(kind: .monthly, used: nil)]),
        ]
        XCTAssertEqual(tightest(rows, now: now)?.provider, .claude)
        XCTAssertEqual(tightest(rows, now: now)?.used, 65)
        XCTAssertNil(tightest([rows[1], rows[3]], now: now))
    }

    func testWindowStates() {
        func window(_ kind: Window.Kind, _ used: Double?, _ hours: Double?) -> Window { Window(kind: kind, used: used, resetsAt: hours.map { now.addingTimeInterval($0 * 3600) }) }
        XCTAssertTrue(window(.fiveHour, 60, 0.9).isEnding(now))
        XCTAssertFalse(window(.fiveHour, 60, 1.1).isEnding(now))
        XCTAssertTrue(window(.weekly, 60, 23).isEnding(now))
        XCTAssertFalse(window(.weekly, 60, 25).isEnding(now))
        XCTAssertTrue(window(.monthly, 0, 71).isEnding(now))
        XCTAssertFalse(window(.fiveHour, 100, 0.5).isEnding(now), "已用完，没有剩余可提醒")
        XCTAssertFalse(window(.fiveHour, 60, -1).isEnding(now))

        XCTAssertTrue(window(.fiveHour, 60, -1).isIdle(now), "过了重置时间按 0% 算")
        XCTAssertFalse(window(.monthly, nil, 5).isIdle(now), "不限量不是 0%")
        XCTAssertFalse(window(.weekly, 95, -1).isHigh(now))
        XCTAssertTrue(window(.fiveHour, 0, 5).isNotStarted(now))
        XCTAssertTrue(window(.fiveHour, 0, nil).isNotStarted(now))
        XCTAssertFalse(window(.fiveHour, 0, 3).isNotStarted(now))
        XCTAssertFalse(window(.fiveHour, 0, -1).isNotStarted(now))
    }

    func testSummaryAndStatusImage() {
        XCTAssertNotNil(NSImage.quotaKiteLogo)
        let empty = StatusImage([]).image()
        XCTAssertFalse(empty.isTemplate)
        XCTAssertEqual(empty.size.width, empty.size.height)
        let soon = now.addingTimeInterval(1800), later = now.addingTimeInterval(4 * 86400)
        let rows = [
            row(.claude, [Window(kind: .fiveHour, used: 30, resetsAt: soon), Window(kind: .weekly, used: 0, resetsAt: later)]),
            row(.claude, [Window(kind: .weekly, used: 90, resetsAt: later)], inMenuBar: false),
            row(.cursor, [Window(kind: .weekly, used: 70, resetsAt: now)]),
            row(.copilot, [Window(kind: .monthly, used: nil)]),
        ]
        let claude = Summary(Array(rows[0...1]), now: now)
        XCTAssertEqual(claude.headline?.used, 30, "大数字优先看当前账户")
        XCTAssertEqual(claude.tags.map(\.text), ["每周 90%", "5 小时 剩 30 分", "每周 0%"], "其他账户的情况用标签提示")
        XCTAssertEqual(Summary([rows[2]], now: now).tags.map(\.text), ["每周 0%", "待刷新"])
        XCTAssertNil(Summary([rows[3]], now: now).headline)

        let status = StatusImage(rows, now: now)
        XCTAssertEqual(status.bars, [.init(provider: .claude, used: 30), .init(provider: .cursor, used: 0)])
        XCTAssertEqual(status.top, .init(provider: .claude, used: 30))
        XCTAssertTrue(status.image().isTemplate)

        let many = zip([Provider.claude, .codex, .cursor, .antigravity, .amp], [50.0, 10, 85, 60, 96]).map { row($0, [Window(kind: .weekly, used: $1, resetsAt: later)]) }
        XCTAssertEqual(StatusImage(many, now: now).visible.map(\.provider), [.claude, .cursor, .antigravity, .amp], "最多 4 根，留下用得最多的，顺序不变")
        XCTAssertFalse(StatusImage(many, now: now).image().isTemplate, "有警示色时不能当模板图")
    }

    func testClickTogglesProduct() {
        let view = QuotaView()
        view.rows = [row(.claude, [Window(kind: .weekly, used: 10)]), row(.codex, [Window(kind: .weekly, used: 20)])]
        var resized = 0, refreshed = 0
        view.onResize = { resized += 1 }
        view.onRefresh = { refreshed += 1 }
        let folded = view.contentHeight
        func click(_ x: CGFloat, _ y: CGFloat) {
            view.frame = NSRect(x: 0, y: 0, width: QuotaView.width, height: view.contentHeight)
            let point = view.convert(NSPoint(x: x, y: y), to: nil)
            view.mouseDown(with: NSEvent.mouseEvent(with: .leftMouseDown, location: point, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!)
        }
        click(100, 46 + 52 + 20)
        XCTAssertEqual(view.expanded, [.codex])
        XCTAssertGreaterThan(view.contentHeight, folded)
        click(100, 46 + 20)
        XCTAssertEqual(view.expanded, [.claude, .codex])
        click(100, 46 + 20)
        click(100, 46 + 52 + 20)
        XCTAssertEqual(view.expanded, [])
        XCTAssertEqual(view.contentHeight, folded)
        XCTAssertEqual(resized, 4)
        click(QuotaView.width - 16 - 22 - 15, 22)
        XCTAssertEqual(refreshed, 1)
    }

    func testEnglish() {
        Language.current = .en
        XCTAssertNil(Settings().language, "没选过时用默认的英文")
        XCTAssertEqual(countdown(now.addingTimeInterval(90000), now: now), "1d 1h")
        XCTAssertEqual(Window(kind: .weekly, group: "Gemini", used: 1).label, "Gemini Weekly")
        let rows = [row(.codex, [Window(kind: .fiveHour, used: 30, resetsAt: now.addingTimeInterval(1800)), Window(kind: .weekly, used: 0)])]
        XCTAssertEqual(Summary(rows, now: now).tags.map(\.text), ["5-hour: 30m left", "Weekly 0%"])
        let failure = Failure.missingTool("gh")
        XCTAssertEqual(failure.text, "gh command not found")
        Language.current = .zh
        XCTAssertEqual(failure.text, "未找到 gh 命令", "切换后已有的错误也要换语言")
    }

    func testUpdateVersions() {
        XCTAssertEqual(UpdateChecker.newer("v0.10.0", than: "0.9.3"), "0.10.0")
        XCTAssertEqual(UpdateChecker.newer("v1.0.1", than: "1.0"), "1.0.1")
        XCTAssertNil(UpdateChecker.newer("v0.3.0", than: "0.3.0"))
        XCTAssertNil(UpdateChecker.newer("v1.0", than: "1.0.0"))
        XCTAssertNil(UpdateChecker.newer("v0.2.0", than: "0.3.0"))
        XCTAssertNil(UpdateChecker.newer("nightly/../x", than: "0.3.0"))
        XCTAssertNil(UpdateChecker.newer("v+1.0", than: "0.3.0"))
        XCTAssertNotEqual(StatusImage([], update: "9.9"), StatusImage([]), "有新版时要重画图标")
        XCTAssertGreaterThan(StatusImage([], update: "9.9").image().size.width, StatusImage([]).image().size.width)
    }

    func testWeeklyUpdateCheckSurvivesRestart() throws {
        XCTAssertEqual(UpdateChecker.delay(since: nil, now: now), 0)
        XCTAssertEqual(UpdateChecker.delay(since: now, now: now), 604800)
        XCTAssertEqual(UpdateChecker.delay(since: now.addingTimeInterval(-604799), now: now), 1)
        XCTAssertEqual(UpdateChecker.delay(since: now.addingTimeInterval(-604800), now: now), 0)
        XCTAssertEqual(UpdateChecker.delay(since: now.addingTimeInterval(60), now: now), 0)

        let release = UpdateChecker.Release(tag: "v0.10.0", digest: nil)
        let settings = Settings(lastUpdateCheck: now.addingTimeInterval(-6 * 3600), latestRelease: release)
        var saved = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(UpdateChecker.delay(since: saved.lastUpdateCheck, now: now), 583200)
        XCTAssertEqual(UpdateChecker.available(in: saved, current: "0.9.3"), release)
        XCTAssertNil(UpdateChecker.available(in: saved, current: "0.10.0"))
        saved.checksForUpdates = false
        XCTAssertNil(UpdateChecker.available(in: saved, current: "0.9.3"))
    }

    func testUpdateAsset() throws {
        let digest = "sha256:ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        let asset = UpdateChecker.Release.asset
        let release = try XCTUnwrap(UpdateChecker.parse(["tag_name": "v0.10.0", "assets": [
            ["name": asset + ".sha256", "digest": "ignored"],
            ["name": asset, "digest": digest, "browser_download_url": "https://example.com/other"]
        ]]))
        XCTAssertEqual(release.version, "0.10.0")
        XCTAssertEqual(release.download.absoluteString, "https://github.com/rootSunc/QuotaKite/releases/download/v0.10.0/QuotaKite.dmg")
        XCTAssertTrue(release.verifies(Data("abc".utf8)))
        XCTAssertFalse(release.verifies(Data("changed".utf8)))
        let missing = try XCTUnwrap(UpdateChecker.parse(["tag_name": "0.10.0"]))
        XCTAssertNil(missing.digest)
        XCTAssertEqual(missing.page.absoluteString, "https://github.com/rootSunc/QuotaKite/releases/tag/0.10.0")
        XCTAssertNil(UpdateChecker.parse(["tag_name": "v0.10.0", "assets": [["name": asset, "digest": "sha256:abc"]]])?.digest)
        XCTAssertNil(UpdateChecker.parse(["tag_name": "nightly/../x"]))
    }

    func testOldSettingsStillLoad() throws {
        let old = #"{"names":{"a":"b"},"hidden":[],"menuBar":{},"cursor":[],"seen":{}}"#
        XCTAssertEqual(try JSONDecoder().decode(Settings.self, from: Data(old.utf8)).names, ["a": "b"])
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
        XCTAssertEqual([18000, 604800, 2_592_000, 0].map { windowKind(seconds: $0) }, [.fiveHour, .weekly, .monthly, .other])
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
