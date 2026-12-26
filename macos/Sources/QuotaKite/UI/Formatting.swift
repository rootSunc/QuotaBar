import AppKit

func tint(_ used: Double) -> NSColor { used >= 95 ? .systemRed : used >= 80 ? .systemOrange : .controlAccentColor }

func countdown(_ date: Date, now: Date = Date(), detailed: Bool = false) -> String {
    if date <= now { return L("Reset", "已重置") }
    let seconds = date.timeIntervalSince(now)
    if seconds < 60 { return L("<1m", "<1 分") }
    let minutes = Int(ceil(seconds / 60))
    if minutes >= 1440 {
        let period = L("\(minutes / 1440)d \(minutes % 1440 / 60)h", "\(minutes / 1440) 天 \(minutes % 1440 / 60) 时")
        return detailed ? period + L(" \(minutes % 60)m", " \(minutes % 60) 分") : period
    }
    return minutes >= 60 ? L("\(minutes / 60)h \(minutes % 60)m", "\(minutes / 60) 时 \(minutes % 60) 分") : L("\(minutes)m", "\(minutes) 分")
}

extension Window {
    /// Leave room for both the progress bar and reset clock on grouped rows.
    var compactLabel: String {
        guard let group else { return label }
        switch kind {
        case .fiveHour: return group + L(" 5h", " 5时")
        case .weekly: return group + L(" 7d", " 每周")
        default: return label
        }
    }

    func resetText(_ now: Date) -> String {
        if isExpired(now) { return L("Refresh due", "待刷新") }
        if isNotStarted(now) { return L("Not started", "未开始") }
        return resetsAt.map { countdown($0, now: now) } ?? "—"
    }

    /// Only show a local clock time for an active, scheduled reset.
    func resetTime(_ now: Date, full: Bool = false) -> String? {
        guard let date = resetsAt, used != nil, date > now, !isNotStarted(now) else { return nil }
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        if full {
            return String(format: "%04d-%02d-%02d %02d:%02d:%02d", parts.year!, parts.month!, parts.day!, parts.hour!, parts.minute!, parts.second!)
        }
        return String(format: "%d/%d %02d:%02d", parts.month!, parts.day!, parts.hour!, parts.minute!)
    }

    func resetDetail(_ now: Date) -> String? {
        guard let date = resetsAt, let time = resetTime(now, full: true) else { return nil }
        let left = countdown(date, now: now, detailed: true)
        return L("\(label) · Resets at \(time) (\(left) left)", "\(label) · \(time) 重置（剩余 \(left)）")
    }
}

func ago(_ date: Date, now: Date = Date()) -> String {
    let minutes = Int(now.timeIntervalSince(date) / 60)
    if minutes < 1 { return L("just now", "刚刚") }
    return minutes < 60 ? L("\(minutes)m ago", "\(minutes) 分钟前") : minutes < 1440 ? L("\(minutes / 60)h ago", "\(minutes / 60) 小时前") : L("\(minutes / 1440)d ago", "\(minutes / 1440) 天前")
}

/// Compact counts for the panel, e.g. 950, 12K or 7.0M.
func short(_ count: Int) -> String {
    var value = Double(count)
    for unit in ["", "K", "M", "B"] {
        if value < 999.5 || unit == "B" { return String(format: unit.isEmpty || value >= 9.95 ? "%.0f" : "%.1f", value) + unit }
        value /= 1000
    }
    return ""
}
