import Foundation

/// Windsurf 把额度缓存在本机数据库里。只读这份缓存，不联网，所以要打开 Windsurf 才会更新。
struct WindsurfSource: Source {
    private static let database = Paths.home + "/Library/Application Support/Windsurf/User/globalStorage/state.vscdb"
    var maxAge: TimeInterval { 86400 }

    private static func cached() -> Reading? {
        guard let modified = [database, database + "-wal"].compactMap(modified).max() else { return nil }
        return parse(json(SQLite.values(database, "SELECT value FROM ItemTable WHERE key = 'windsurf.settings.cachedPlanInfo'")?.first), at: modified)
    }

    func discover(_ settings: Settings) -> [Account] {
        Self.cached() == nil ? [] : [Account(provider: .windsurf, id: "default", label: L("Default account", "默认账户"), home: nil, isCurrent: true)]
    }
    func local(_ account: Account, _ settings: Settings, changed: Set<String>?) -> Reading? { Self.cached() }
    func remote(_ account: Account) -> FetchResult {
        guard let reading = Self.cached(), -reading.at.timeIntervalSinceNow < maxAge else { return .failed(.renew("Windsurf")) }
        return .ok(reading)
    }

    /// 新套餐给每天和每周的剩余比例；旧套餐只有每月的次数
    static func parse(_ root: JSON?, at: Date) -> Reading? {
        let quota = root?["quotaUsage"] as? JSON, usage = root?["usage"] as? JSON
        var windows = [("daily", Window.Kind.daily), ("weekly", .weekly)].compactMap { name, kind -> Window? in
            guard let left = number(quota?[name + "RemainingPercent"]) else { return nil }
            return Window(kind: kind, used: 100 - left, resetsAt: epochDate(quota?[name + "ResetAtUnix"]))
        }
        if windows.isEmpty {
            let end = number(root?["endTimestamp"]).map { Date(timeIntervalSince1970: $0 / 1000) }
            windows = [("messages", "Messages", "Chat"), ("flowActions", "FlowActions", "Flow")].compactMap { name, suffix, group in
                guard let total = number(usage?[name]), total > 0, let used = number(usage?["used" + suffix]) ?? number(usage?["remaining" + suffix]).map({ total - $0 }) else { return nil }
                return Window(kind: .monthly, group: group, used: min(100, max(0, used / total * 100)), resetsAt: end)
            }
        }
        return windows.isEmpty ? nil : Reading(windows: windows, at: at, plan: root?["planName"] as? String)
    }
}
