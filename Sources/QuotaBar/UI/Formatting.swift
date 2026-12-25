import AppKit

func tint(_ used: Double) -> NSColor { used >= 95 ? .systemRed : used >= 80 ? .systemOrange : .controlAccentColor }

func countdown(_ date: Date, now: Date = Date()) -> String {
    let minutes = Int(date.timeIntervalSince(now) / 60)
    if minutes <= 0 { return L("Reset", "已重置") }
    if minutes >= 1440 { return L("\(minutes / 1440)d \(minutes % 1440 / 60)h", "\(minutes / 1440) 天 \(minutes % 1440 / 60) 时") }
    return minutes >= 60 ? L("\(minutes / 60)h \(minutes % 60)m", "\(minutes / 60) 时 \(minutes % 60) 分") : L("\(minutes)m", "\(minutes) 分")
}

func ago(_ date: Date, now: Date = Date()) -> String {
    let minutes = Int(now.timeIntervalSince(date) / 60)
    if minutes < 1 { return L("just now", "刚刚") }
    return minutes < 60 ? L("\(minutes)m ago", "\(minutes) 分钟前") : minutes < 1440 ? L("\(minutes / 60)h ago", "\(minutes / 60) 小时前") : L("\(minutes / 1440)d ago", "\(minutes / 1440) 天前")
}
