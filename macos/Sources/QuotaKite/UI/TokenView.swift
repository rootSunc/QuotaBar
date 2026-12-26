import AppKit

/// Hovering over the chart temporarily switches the summary and table to one day.
final class TokenView: PanelView {
    private static let chartFrame = NSRect(x: margin, y: 104, width: width - 2 * margin, height: 64)
    private static let tableTop: CGFloat = 200, line: CGFloat = 32
    private(set) var hoveredDay: Int?
    private var chartTracking: NSTrackingArea?

    var stats = TokenStats()
    var isScanning = false
    var onBack: () -> Void = {}
    private var backButton: NSRect { NSRect(x: Self.margin - 6, y: 11, width: 20, height: 24) }

    /// Show when records start for tools with fewer than 30 days of history.
    private var notes: [String] {
        let start = TokenStats.day(back: TokenStats.span - 1)
        let partial = stats.providers.compactMap { provider in stats.firstDay(provider).flatMap { $0 > start ? name(provider) + " " + shortDay($0) : nil } }
        return [L("Approximate. Includes context re-read from the cache.", "大致数字，包含从缓存重读的上下文。")]
            + (partial.isEmpty ? [] : stride(from: 0, to: partial.count, by: 3).map { index in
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

        let now = Date(), chart = TokenChart(stats, now: now)
        let selection = hoveredDay.map { chart.days[$0] }
        let day = selection ?? chart.days[TokenChart.count - 1]
        let missing = selection != nil && day.amounts.isEmpty
        let count = day.total.total
        let total = missing ? "—" : selection == nil || count >= 10_000_000_000 ? short(count) : count.formatted(.number.locale(Locale(identifier: "en_US")))
        let size: CGFloat = selection == nil ? 26 : total.count > 11 ? 16 : 20
        let width = text(total, left, Self.header + (26 - size), size, .semibold, max: 143)
        text(selection?.date ?? L("today", "今天"), left + width + 7, Self.header + 13, 12, .medium, selection == nil ? .secondaryLabelColor : .controlAccentColor)
        let cache = short(day.total.cached)
        let note = missing ? L("No records", "暂无记录") : L("\(cache) from cache", "其中缓存 \(cache)")
        text(note, right, Self.header + 14, 11, .regular, .secondaryLabelColor, alignRight: true, max: 100)
        drawChart(chart)

        let columns = [right - 128, right - 62, right]
        let titles = selection == nil ? [L("Today", "今天"), L("7 days", "7 天"), L("30 days", "30 天")]
                                      : [L("Total", "合计"), L("New", "新增"), L("Cached", "缓存")]
        for (title, x) in zip(titles, columns) { text(title, x, Self.tableTop, 10.5, .regular, .secondaryLabelColor, alignRight: true) }
        var y = Self.tableTop + 22
        for provider in stats.providers {
            NSColor.separatorColor.setFill()
            NSRect(x: left, y: y - 2, width: right - left, height: 0.5).fill()
            icon(provider).draw(in: NSRect(x: left, y: y + 5, width: 20, height: 20), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            text(name(provider), left + 28, y + 7, 12.5, .medium)
            let counts: [Int?]
            if let selection {
                let tokens = selection.amounts[provider.rawValue]
                counts = [tokens?.total, tokens?.new, tokens?.cached]
            } else {
                counts = [1, 7, TokenStats.span].map { stats.total(provider, days: $0, now: now).total }
            }
            for (index, count) in counts.enumerated() {
                text(count.map(short) ?? "—", columns[index], y + 7, 12.5, index == 0 ? .semibold : .regular, (count ?? 0) == 0 ? .tertiaryLabelColor : .labelColor, alignRight: true)
            }
            y += Self.line
        }
        y += 8
        for note in notes { text(note, left, y, 10.5, .regular, .tertiaryLabelColor, max: right - left); y += 15 }
    }

    private func name(_ provider: Provider) -> String { provider == .claude ? "Claude Code" : provider.name }

    private func drawChart(_ chart: TokenChart) {
        let frame = Self.chartFrame, left = frame.minX, right = frame.maxX, base = frame.maxY
        let values = chart.days.map { $0.total.total }
        let top = values.max() ?? 0, step = TokenChart.step(frame.width)
        for (index, value) in values.enumerated() {
            let height = top == 0 ? 0 : frame.height * CGFloat(value) / CGFloat(top), x = left + CGFloat(index) * step
            let bar = NSRect(x: x, y: base - max(2, height), width: step - TokenChart.gap, height: max(2, height))
            if hoveredDay == index {
                NSColor.controlAccentColor.withAlphaComponent(0.13).setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: frame.minY, width: bar.width, height: frame.height), xRadius: 3, yRadius: 3).fill()
            }
            let selected = index == (hoveredDay ?? TokenChart.count - 1)
            (value == 0 ? NSColor.labelColor.withAlphaComponent(0.12) : NSColor.controlAccentColor.withAlphaComponent(selected ? 1 : 0.5)).setFill()
            NSBezierPath(roundedRect: bar, xRadius: min(2.5, bar.height / 2), yRadius: min(2.5, bar.height / 2)).fill()
            if hoveredDay == nil, value == top, top > 0, index < TokenChart.count - 1, values.firstIndex(of: top) == index {
                let label = short(value), size = (label as NSString).size(withAttributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .regular)]).width
                text(label, min(max(left, bar.midX - size / 2), right - size), bar.minY - 14, 10, .regular, .secondaryLabelColor)
            }
        }
        text(shortDay(chart.days[0].date), left, base + 4, 10, .regular, .tertiaryLabelColor)
        text(L("Today", "今天"), right, base + 4, 10, .regular, .tertiaryLabelColor, alignRight: true)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if chartTracking == nil {
            let area = NSTrackingArea(rect: Self.chartFrame, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways], owner: self)
            addTrackingArea(area)
            chartTracking = area
        }
    }

    func hover(at point: NSPoint?) {
        let frame = Self.chartFrame
        let index = point.flatMap { frame.contains($0) && !stats.days.isEmpty ? TokenChart.index(at: $0.x - frame.minX, width: frame.width) : nil }
        if hoveredDay != index { hoveredDay = index; needsDisplay = true }
    }

    override func mouseEntered(with event: NSEvent) { mouseMoved(with: event) }
    override func mouseMoved(with event: NSEvent) { hover(at: convert(event.locationInWindow, from: nil)) }
    override func mouseExited(with event: NSEvent) { hover(at: nil) }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if menuButton.contains(point) { onMenu?(self, NSPoint(x: menuButton.minX, y: menuButton.maxY + 4)) }
        else if point.y < Self.header, point.x < Self.width / 2 { onBack() }
    }

    override func accessibilityChildren() -> [Any]? {
        let summary = NSAccessibilityElement()
        summary.setAccessibilityRole(.staticText)
        summary.setAccessibilityParent(self)
        summary.setAccessibilityFrameInParentSpace(NSRect(x: 0, y: 0, width: bounds.width, height: max(0, bounds.height - Self.header)))
        summary.setAccessibilityValue(stats.providers.isEmpty ? L("No data", "无数据") : stats.providers.map { provider in
            name(provider) + " " + [(L("today", "今天"), 1), (L("7 days", "7 天"), 7), (L("30 days", "30 天"), TokenStats.span)].map { "\($0.0) \(short(stats.total(provider, days: $0.1).total))" }.joined(separator: L(", ", "，"))
        }.joined(separator: "；"))
        return [button(L("Back to quotas", "返回额度"), backButton) { [weak self] in self?.onBack() }, accessibilityMenuButton(), summary]
    }
}
