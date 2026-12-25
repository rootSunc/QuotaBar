import AppKit

/// Token 用量面板：今天的合计、近 14 天柱状图、各产品今天 / 7 天 / 30 天
final class TokenView: PanelView {
    private static let chart: CGFloat = 64, chartTop: CGFloat = 104, tableTop: CGFloat = 200, line: CGFloat = 32, bars = 14

    var stats = TokenStats()
    var isScanning = false
    var onBack: () -> Void = {}
    private var backButton: NSRect { NSRect(x: Self.margin - 6, y: 11, width: 20, height: 24) }

    /// 记录不满 30 天的产品，标出从哪天开始
    private var notes: [String] {
        let start = TokenStats.day(back: TokenStats.span - 1)
        let partial = stats.providers.compactMap { provider in stats.firstDay(provider).flatMap { $0 > start ? name(provider) + " " + shortDay($0) : nil } }
        return [L("Approximate. Cached context isn't included in the totals.", "大致数字，合计不含从缓存重读的上下文。")]
            + (partial.isEmpty ? [] : stride(from: 0, to: partial.count, by: 3).map { index in   // 每行最多三个
                (index == 0 ? L("Records start: ", "最早记录：") : "") + partial[index..<min(index + 3, partial.count)].joined(separator: L(", ", "，"))
            })
    }

    override var contentHeight: CGFloat {
        stats.providers.isEmpty ? Self.header + 44 : Self.tableTop + 22 + CGFloat(stats.providers.count) * Self.line + 10 + CGFloat(notes.count) * 15 + 12
    }

    /// 2026-12-05 → 12/5
    private func shortDay(_ day: String) -> String { day.split(separator: "-").dropFirst().compactMap { Int($0).map(String.init) }.joined(separator: "/") }

    override func drawContent() {
        let left = Self.margin, right = Self.width - Self.margin
        symbol("chevron.left", in: backButton, 12, .secondaryLabelColor)
        text(L("Token Usage", "Token 用量"), left + 18, 14, 14, .semibold)
        drawMenuButton()
        if isScanning, stats.providers.isEmpty == false { text(L("Updating…", "统计中…"), menuButton.minX - 4, 16, 11, .regular, .secondaryLabelColor, alignRight: true) }
        guard !stats.providers.isEmpty else {
            text(isScanning ? L("Counting…", "正在统计…") : L("No token records found in the last 30 days", "近 30 天没有找到 Token 记录"), left, Self.header + 8, 12, .regular, .secondaryLabelColor, max: right - left)
            return
        }

        let today = stats.total(days: 1)
        let width = text(short(today.new), left, Self.header, 26, .semibold)
        text(L("today", "今天"), left + width + 7, Self.header + 13, 12, .regular, .secondaryLabelColor)
        text(L("+ \(short(today.cached)) cached", "另有缓存 \(short(today.cached))"), right, Self.header + 14, 11, .regular, .tertiaryLabelColor, alignRight: true)
        drawChart(left, right)

        let columns = [right - 128, right - 62, right]
        for (title, x) in zip([L("Today", "今天"), L("7 days", "7 天"), L("30 days", "30 天")], columns) { text(title, x, Self.tableTop, 10.5, .regular, .tertiaryLabelColor, alignRight: true) }
        var y = Self.tableTop + 22
        for provider in stats.providers {
            NSColor.separatorColor.setFill()
            NSRect(x: left, y: y - 2, width: right - left, height: 0.5).fill()
            icon(provider).draw(in: NSRect(x: left, y: y + 5, width: 20, height: 20), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            text(name(provider), left + 28, y + 7, 12.5, .medium)
            for (index, days) in [1, 7, TokenStats.span].enumerated() {
                let count = stats.total(provider, days: days).new
                text(short(count), columns[index], y + 7, 12.5, index == 0 ? .semibold : .regular, count == 0 ? .tertiaryLabelColor : .labelColor, alignRight: true)
            }
            y += Self.line
        }
        y += 8
        for note in notes { text(note, left, y, 10.5, .regular, .tertiaryLabelColor, max: right - left); y += 15 }
    }

    private func name(_ provider: Provider) -> String { provider == .claude ? "Claude Code" : provider == .cursor ? "Grok Bot" : provider.name }

    private func drawChart(_ left: CGFloat, _ right: CGFloat) {
        let values = (0..<Self.bars).reversed().map { back in stats.days[TokenStats.day(back: back)]?.values.reduce(0) { $0 + $1.new } ?? 0 }
        let top = values.max() ?? 0, step = (right - left + 5) / CGFloat(Self.bars), base = Self.chartTop + Self.chart
        for (index, value) in values.enumerated() {
            let height = top == 0 ? 0 : Self.chart * CGFloat(value) / CGFloat(top), x = left + CGFloat(index) * step
            (value == 0 ? NSColor.labelColor.withAlphaComponent(0.12) : NSColor.controlAccentColor.withAlphaComponent(index == Self.bars - 1 ? 1 : 0.5)).setFill()
            let bar = NSRect(x: x, y: base - max(2, height), width: step - 5, height: max(2, height))
            NSBezierPath(roundedRect: bar, xRadius: min(2.5, bar.height / 2), yRadius: min(2.5, bar.height / 2)).fill()
            // 只标最高的一天；今天的数字上面已有
            if value == top, top > 0, index < Self.bars - 1, values.firstIndex(of: top) == index {
                let label = short(value), size = (label as NSString).size(withAttributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .regular)]).width
                text(label, min(max(left, bar.midX - size / 2), right - size), bar.minY - 14, 10, .regular, .secondaryLabelColor)
            }
        }
        text(shortDay(TokenStats.day(back: Self.bars - 1)), left, base + 4, 10, .regular, .tertiaryLabelColor)
        text(L("Today", "今天"), right, base + 4, 10, .regular, .tertiaryLabelColor, alignRight: true)
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if menuButton.contains(point) { onMenu?(self, NSPoint(x: menuButton.minX, y: menuButton.maxY + 4)) }
        else if point.y < Self.header, point.x < Self.width / 2 { onBack() }   // 标题也能点
    }

    override func accessibilityChildren() -> [Any]? {
        let summary = NSAccessibilityElement()
        summary.setAccessibilityRole(.staticText)
        summary.setAccessibilityParent(self)
        summary.setAccessibilityFrameInParentSpace(NSRect(x: 0, y: 0, width: bounds.width, height: max(0, bounds.height - Self.header)))
        summary.setAccessibilityValue(stats.providers.isEmpty ? L("No data", "无数据") : stats.providers.map { provider in
            name(provider) + " " + [(L("today", "今天"), 1), (L("7 days", "7 天"), 7), (L("30 days", "30 天"), TokenStats.span)].map { "\($0.0) \(short(stats.total(provider, days: $0.1).new))" }.joined(separator: L(", ", "，"))
        }.joined(separator: "；"))
        return [button(L("Back to quotas", "返回额度"), backButton) { [weak self] in self?.onBack() }, accessibilityMenuButton(), summary]
    }
}
