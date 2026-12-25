import Foundation

enum Provider: String, CaseIterable, Codable {
    case claude, codex, cursor, antigravity, copilot

    var name: String {
        switch self {
        case .claude: "Claude"
        case .codex: "Codex"
        case .cursor: "Cursor"
        case .antigravity: "Antigravity"
        case .copilot: "Copilot"
        }
    }
    /// 菜单栏里的缩写
    var abbreviation: String {
        switch self {
        case .claude: "CL"
        case .codex: "CX"
        case .cursor: "CU"
        case .antigravity: "AG"
        case .copilot: "CP"
        }
    }
}

/// 一个额度窗口。`used` 为已用百分比，nil 表示不限量或没有百分比。
struct Window: Codable, Equatable {
    enum Kind: String, Codable { case fiveHour, weekly, monthly, other }
    var kind: Kind
    /// 同一账户有多组额度时的组名，如 Gemini
    var group: String?
    var used: Double?
    var resetsAt: Date?
    /// 不限量时已用的 credits
    var credits: Double?

    var label: String {
        let name = switch kind {
        case .fiveHour: L("5-hour", "5 小时")
        case .weekly: L("Weekly", "每周")
        case .monthly: L("Monthly", "每月")
        case .other: L("Quota", "额度")
        }
        return [group, name].compactMap { $0 }.joined(separator: " ")
    }
    var unlimitedText: String { L("Unlimited", "不限量") + (credits.map { L(" · \(Int($0)) credits used", " · 已用 \(Int($0)) credits") } ?? "") }

    func isExpired(_ now: Date = Date()) -> Bool { resetsAt.map { $0 <= now } ?? false }

    /// 现在的已用百分比：过了重置时间就是 0
    func current(_ now: Date = Date()) -> Double? { used.map { isExpired(now) ? 0 : $0 } }
    /// 显示为 0%：还没用过，或已重置
    func isIdle(_ now: Date = Date()) -> Bool { current(now).map { $0.rounded() <= 0 } ?? false }
    func isHigh(_ now: Date = Date()) -> Bool { (current(now) ?? 0) >= 80 }
    /// 快到重置时间而额度还有剩：5 小时窗口剩 1 小时，每周剩 1 天，每月剩 3 天
    func isEnding(_ now: Date = Date()) -> Bool {
        guard let resetsAt, let used = current(now), used < 99.5, !isExpired(now) else { return false }
        return resetsAt.timeIntervalSince(now) <= (kind == .fiveHour ? 3600 : kind == .weekly ? 86400 : 3 * 86400)
    }
    /// 滚动窗口用过一次才开始计时；没开始时重置时间一直停在整个窗口之后
    func isNotStarted(_ now: Date = Date()) -> Bool {
        isIdle(now) && !isExpired(now) && (resetsAt.map { $0.timeIntervalSince(now) >= length * 0.98 } ?? true)
    }
    private var length: TimeInterval { kind == .fiveHour ? 5 * 3600 : kind == .weekly ? 7 * 86400 : 30 * 86400 }
}

/// 一次登录。`home` 是登录所在的目录；nil 表示 CLI 的默认位置。
struct Account: Equatable {
    var provider: Provider
    var id: String
    var label: String
    var home: String?
    var isCurrent: Bool

    var key: String { provider.rawValue + ":" + id }
}

struct Reading: Codable, Equatable {
    var windows: [Window]
    var at: Date
    var plan: String?
}

enum FetchResult {
    case ok(Reading)
    case failed(Failure, retryAfter: TimeInterval? = nil)
}

/// 界面上的一个账户
struct Row: Equatable {
    var account: Account
    var name: String
    var inMenuBar: Bool
    var reading: Reading?
    var error: Failure?
    /// 数据已旧到可能不准
    var isStale = false
}

/// 参与菜单栏的账户里，已用比例最高的窗口。不限量和已过重置时间的窗口不算。
func tightest(_ rows: [Row], now: Date = Date()) -> (provider: Provider, window: Window, used: Double)? {
    var best: (provider: Provider, window: Window, used: Double)?
    for row in rows where row.inMenuBar {
        for window in row.reading?.windows ?? [] where !window.isExpired(now) {
            if let used = window.used, used > (best?.used ?? -1) { best = (row.account.provider, window, used) }
        }
    }
    return best
}

/// 窗口名按时长判断，不按服务端的 primary / secondary 判断
func windowKind(seconds: Double) -> Window.Kind {
    seconds <= 0 ? .other : seconds <= 6 * 3600 ? .fiveHour : seconds <= 8 * 86400 ? .weekly : .monthly
}

// MARK: - JSON

typealias JSON = [String: Any]

func json(_ data: Data?) -> JSON? {
    data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? JSON }
}

func number(_ value: Any?) -> Double? {
    (value as? NSNumber)?.doubleValue ?? (value as? String).flatMap(Double.init)
}

private let iso: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter
}()

/// ISO 8601，小数秒位数不限
func isoDate(_ value: Any?) -> Date? {
    guard var text = value as? String else { return nil }
    if let dot = text.firstIndex(of: "."), let end = text[dot...].firstIndex(where: { "Z+-".contains($0) }) {
        text.removeSubrange(dot..<end)
    }
    return iso.date(from: text)
}

func epochDate(_ value: Any?) -> Date? {
    number(value).map { Date(timeIntervalSince1970: $0) }
}

/// JWT 的声明部分。只用来识别账户，不校验签名。
func jwtClaims(_ token: String) -> JSON? {
    let parts = token.split(separator: ".")
    guard parts.count == 3 else { return nil }
    var body = parts[1].replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
    while body.count % 4 != 0 { body += "=" }
    return json(Data(base64Encoded: body))
}
