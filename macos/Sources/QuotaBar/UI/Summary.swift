import AppKit

/// 一个产品折叠时显示的内容
struct Summary {
    enum Kind { case ending, idle, problem, high }
    struct Tag { var kind: Kind; var text: String }
    /// 右侧的大数字：优先取参与菜单栏的账户里最紧张的窗口
    var headline: (window: Window, used: Double)?
    var tags: [Tag] = []

    init(_ rows: [Row], now: Date = Date()) {
        func highest(_ rows: [Row]) -> (window: Window, used: Double)? {
            rows.flatMap { $0.reading?.windows ?? [] }.compactMap { window in window.current(now).map { (window, $0) } }.max { $0.1 < $1.1 }
        }
        headline = highest(rows.filter(\.inMenuBar)) ?? highest(rows)
        let windows = rows.flatMap { $0.reading?.windows ?? [] }

        let high = windows.filter { $0.isHigh(now) && $0 != headline?.window }
        if !high.isEmpty { tags.append(Tag(kind: .high, text: high.count == 1 ? "\(high[0].label) \(Int(high[0].used!.rounded()))%" : L("\(high.count) low", "\(high.count) 项快用完"))) }
        let ending = windows.filter { $0.isEnding(now) }.sorted { $0.resetsAt! < $1.resetsAt! }
        if let first = ending.first {
            tags.append(Tag(kind: .ending, text: ending.count == 1 ? L("\(first.label): \(countdown(first.resetsAt!, now: now)) left", "\(first.label) 剩 \(countdown(first.resetsAt!, now: now))") : L("\(ending.count) reset soon, first \(countdown(first.resetsAt!, now: now))", "\(ending.count) 项快重置，最早 \(countdown(first.resetsAt!, now: now))")))
        }
        let idle = windows.filter { $0.isIdle(now) }
        if !idle.isEmpty { tags.append(Tag(kind: .idle, text: idle.count == 1 ? "\(idle[0].label) 0%" : L("\(idle.count) at 0%", "\(idle.count) 项 0%"))) }
        if windows.contains(where: { $0.isExpired(now) }) || rows.contains(where: \.isStale) { tags.append(Tag(kind: .problem, text: L("Needs refresh", "待刷新"))) }
        else if rows.contains(where: { $0.error != nil && $0.error != .tokensOnly }) { tags.append(Tag(kind: .problem, text: L("Check failed", "查询失败"))) }
    }
}

extension Summary.Kind {
    var color: NSColor {
        switch self {
        case .ending: .systemPurple
        case .idle: .systemGreen
        case .problem: .systemGray
        case .high: .systemOrange
        }
    }
}
