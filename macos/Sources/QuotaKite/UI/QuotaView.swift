import AppKit

/// Quota panel
final class QuotaView: PanelView, NSViewToolTipOwner {
    private static let product: CGFloat = 52, line: CGFloat = 20, accountLine: CGFloat = 19, indent: CGFloat = 34

    var rows: [Row] = []
    var isLoaded = true
    var isRefreshing = false
    /// Products start collapsed each time the panel opens.
    var expanded = Set<Provider>()
    var showsTokens = true {
        didSet {
            guard oldValue != showsTokens else { return }
            window?.invalidateCursorRects(for: self)
            updateToolTips()
        }
    }
    var onTokens: () -> Void = {}
    /// Today's token count for products without quota readings.
    var tokensToday: [Provider: Int] = [:]
    /// Offer manual setup if no tools were found.
    var onAdd: (NSView, NSPoint) -> Void = { _, _ in }
    private var addButton: NSRect? { sections.isEmpty && isLoaded ? NSRect(x: Self.margin, y: Self.header + 28, width: 160, height: 24) : nil }
    var onRefresh: () -> Void = {}
    var onResize: () -> Void = {}
    private var refreshButton: NSRect { menuButton.offsetBy(dx: -28, dy: 0) }
    private var tokensButton: NSRect { refreshButton.offsetBy(dx: -26, dy: 0) }
    private var tokensLabel: String { L("View token usage", "查看 Token 用量") }
    private struct ResetTarget: Equatable { let frame: NSRect; let window: Window }
    private var resetTargets: [ResetTarget] = []
    private var tooltipWindows: [NSView.ToolTipTag: Window] = [:]

    private struct Section { var provider: Provider; var rows: [Row]; var y: CGFloat; var height: CGFloat }
    private var sections: [Section] {
        var y = Self.header
        return Provider.allCases.compactMap { provider in
            let list = rows.filter { $0.account.provider == provider }
            if list.isEmpty { return nil }
            var height = Self.product
            if expanded.contains(provider) {
                height += list.reduce(CGFloat(0)) { $0 + Self.accountLine + CGFloat(max(1, $1.reading?.windows.count ?? 0)) * Self.line } + CGFloat(list.count - 1) * 8 + 10
            }
            defer { y += height }
            return Section(provider: provider, rows: list, y: y, height: height)
        }
    }

    override var contentHeight: CGFloat { sections.last.map { $0.y + $0.height + 4 } ?? Self.header + (isLoaded ? 66 : 44) }

    // MARK: Drawing

    override func drawContent() {
        let left = Self.margin, right = Self.width - Self.margin, sections = sections
        let now = Date()
        var targets: [ResetTarget] = []
        let logo = NSRect(x: left - 2, y: 13, width: 20, height: 20)
        NSImage.quotaKiteLogo?.draw(in: logo, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        let titleX = NSImage.quotaKiteLogo == nil ? left : logo.maxX + 2
        let titleWidth = text("QuotaKite", titleX, 15, 13, .semibold)
        drawMenuButton()
        if showsTokens {
            let accent = NSColor.controlAccentColor
            accent.withAlphaComponent(0.12).setFill()
            NSBezierPath(roundedRect: tokensButton.insetBy(dx: 2, dy: 1), xRadius: 6, yRadius: 6).fill()
            symbol("chart.bar.fill", in: tokensButton, 12, accent)
        }
        symbol("arrow.clockwise", in: refreshButton, 12, isRefreshing ? .tertiaryLabelColor : .secondaryLabelColor)
        overview(from: titleX + titleWidth + 6, to: (showsTokens ? tokensButton : refreshButton).minX - 4)
        if sections.isEmpty { text(isLoaded ? L("No signed-in AI tools found on this Mac", "没有在本机检测到已登录的 AI 工具") : L("Loading…", "正在读取…"), left, Self.header + 8, 12, .regular, .secondaryLabelColor) }

        if let addButton { text(L("Add a tool…", "手动添加…"), addButton.minX, addButton.minY + 4, 12, .medium, .controlAccentColor) }

        for section in sections {
            NSColor.separatorColor.setFill()
            NSRect(x: left, y: section.y, width: right - left, height: 0.5).fill()
            let summary = Summary(section.rows, now: now)
            drawProduct(section, summary, left, right, now)
            if let window = summary.headline?.window, window.resetTime(now) != nil {
                let frame = NSRect(x: right - 176, y: section.y, width: 160, height: Self.product)
                targets.append(ResetTarget(frame: frame, window: window))
            }
            guard expanded.contains(section.provider) else { continue }
            var y = section.y + Self.product
            for (index, row) in section.rows.enumerated() {
                if index > 0 { y += 8 }
                if row.account.isCurrent {
                    NSColor.systemGreen.setFill()
                    NSBezierPath(ovalIn: NSRect(x: left + Self.indent, y: y + 5.5, width: 5, height: 5)).fill()
                }
                status(row, from: left + Self.indent + (row.account.isCurrent ? 9 : 0), to: right, y: y + 1)
                y += Self.accountLine
                let windows = row.reading?.windows ?? []
                if windows.isEmpty {
                    text(row.error?.text ?? L("Loading…", "正在读取…"), left + Self.indent, y + 2, 11, .regular, .tertiaryLabelColor, max: right - left - Self.indent)
                    y += Self.line
                }
                for window in windows {
                    let time = window.resetTime(now)
                    draw(window, row, y, right, time, now)
                    if time != nil {
                        let frame = NSRect(x: left + Self.indent, y: y, width: right - left - Self.indent, height: Self.line)
                        targets.append(ResetTarget(frame: frame, window: window))
                    }
                    y += Self.line
                }
            }
        }
        if targets != resetTargets {
            resetTargets = targets
            updateToolTips()
        }
    }

    /// Quota counts also serve as the color legend.
    private func overview(from left: CGFloat, to right: CGFloat) {
        if isRefreshing { text(L("Refreshing…", "刷新中…"), right, 16, 11, .regular, .secondaryLabelColor, alignRight: true); return }
        let windows = rows.flatMap { $0.reading?.windows ?? [] }
        let idle = windows.filter { $0.isIdle() }.count, ending = windows.filter { $0.isEnding() }.count, high = windows.filter { $0.isHigh() }.count
        let largest = min(idle, ending, high) > 0 ? max(idle, ending, high) : 0
        let counts: [(String, Int, Summary.Kind)] = [
            ("0%", idle, .idle),
            (L(largest >= 10 ? "Soon" : "Resets soon", largest >= 100 ? "重置" : "快重置"), ending, .ending),
            (L("Low", largest >= 100 ? "将尽" : "快用完"), high, .high)
        ]
        let (size, inset, gap): (CGFloat, CGFloat, CGFloat)
        if largest == 0 { (size, inset, gap) = (11, 9, 10) }
        else if largest >= 10 { (size, inset, gap) = (9.5, 8, 4) }
        else if Language.current == .en { (size, inset, gap) = (10, 8, 4) }
        else { (size, inset, gap) = (10.5, 8, 8) }
        var edge = right
        for (name, count, kind) in counts where count > 0 {
            guard edge - inset > left else { break }
            edge -= text("\(name) \(count)", edge, 16, size, .medium, .secondaryLabelColor, alignRight: true, max: edge - left - inset) + inset
            kind.color.setFill()
            NSBezierPath(ovalIn: NSRect(x: edge, y: 20, width: 6, height: 6)).fill()
            edge -= gap
        }
    }

    /// The right side summarizes the window closest to its limit.
    private func drawProduct(_ section: Section, _ summary: Summary, _ left: CGFloat, _ right: CGFloat, _ now: Date) {
        let y = section.y, x = left + Self.indent, edge = right - 16
        icon(section.provider).draw(in: NSRect(x: left, y: y + 14, width: 24, height: 24), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        let nameWidth = text(section.provider.name, x, y + 9, 13, .semibold)
        if section.rows.count > 1 { text(L("\(section.rows.count) accounts", "\(section.rows.count) 个账户"), x + nameWidth + 6, y + 11, 10.5, .regular, .tertiaryLabelColor) }
        symbol(expanded.contains(section.provider) ? "chevron.down" : "chevron.right", in: NSRect(x: right - 9, y: y + 20, width: 10, height: 12), 9, .secondaryLabelColor)

        var detail: CGFloat = 0
        if let (window, used) = summary.headline {
            text("\(Int(used.rounded()))%", edge, y + 7, 15, .semibold, used >= 80 ? tint(used) : window.isIdle() ? .systemGreen : .labelColor, alignRight: true)
            detail = text(window.label + " · " + window.resetText(now), edge, y + 28, 10.5, .regular, .tertiaryLabelColor, alignRight: true, max: 160)
        } else if let count = tokensToday[section.provider], !section.rows.contains(where: { $0.reading != nil }) {
            text(short(count), edge, y + 7, 15, .semibold, alignRight: true)
            detail = text(L("tokens today", "今天的 Token"), edge, y + 28, 10.5, .regular, .tertiaryLabelColor, alignRight: true)
        } else {
            let unlimited = section.rows.contains { $0.reading != nil }
            text(unlimited ? L("Unlimited", "不限量") : section.rows.contains { $0.error != nil } ? L("No data", "无数据") : L("Loading…", "正在读取…"), edge, y + 10, 12, .regular, .secondaryLabelColor, alignRight: true)
        }

        var tagX = x
        for tag in summary.tags {
            let width = ceil((tag.text as NSString).size(withAttributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .medium)]).width) + 10
            guard tagX + width <= edge - detail - 6 else { break }
            let frame = NSRect(x: tagX, y: y + 27, width: width, height: 16)
            tag.kind.color.withAlphaComponent(0.16).setFill()
            NSBezierPath(roundedRect: frame, xRadius: 4.5, yRadius: 4.5).fill()
            text(tag.text, tagX + 5, y + 28.5, 10, .medium, readable(tag.kind.color))
            tagX += width + 5
        }
        if summary.tags.isEmpty { text(section.rows.count == 1 ? section.rows[0].name : L("All good", "状态正常"), x, y + 28, 10.5, .regular, .tertiaryLabelColor, max: edge - detail - 8 - x) }
    }

    /// Plan and account on the left, last update or error on the right.
    private func status(_ row: Row, from x: CGFloat, to right: CGFloat, y: CGFloat) {
        var used: CGFloat = 0
        if let reading = row.reading {
            let note = row.isStale ? ago(reading.at) + (row.error.map { L(", ", "，") + $0.text } ?? L(", may be outdated", "，可能已变")) : ago(reading.at)
            used = text(note, right, y, 10.5, .regular, row.isStale ? .systemOrange : .tertiaryLabelColor, alignRight: true, max: 170)
        }
        text([row.reading?.plan, row.name].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "), x, y, 11, .regular, .secondaryLabelColor, max: right - x - used - 8)
    }

    private func draw(_ window: Window, _ row: Row, _ y: CGFloat, _ right: CGFloat, _ time: String?, _ now: Date) {
        let grouped = row.reading?.windows.contains { $0.group != nil } == true
        let x = Self.margin + Self.indent, bar = x + (grouped ? 90 : 52)
        let percent = right - 132
        text(window.compactLabel, x, y + 2, grouped ? 10.5 : 11, .regular, .secondaryLabelColor, max: bar - x - 4)
        guard let used = window.used else {
            text(window.unlimitedText, bar, y + 2, 11, .regular, .secondaryLabelColor, max: right - bar)
            return
        }
        let track = NSRect(x: bar, y: y + 6.5, width: percent - 40 - bar, height: 5), shown = window.isExpired(now) ? 0 : min(100, max(0, used))
        NSColor.labelColor.withAlphaComponent(0.1).setFill()
        NSBezierPath(roundedRect: track, xRadius: 2.5, yRadius: 2.5).fill()
        if shown > 0 {
            var fill = track
            fill.size.width = max(5, track.width * shown / 100)
            let color = tint(shown), strength: CGFloat = row.account.isCurrent && !row.isStale ? 1 : 0.6
            NSGradient(starting: color.withAlphaComponent(0.7 * strength), ending: color.withAlphaComponent(strength))?
                .draw(in: NSBezierPath(roundedRect: fill, xRadius: 2.5, yRadius: 2.5), angle: 0)
        }
        let idle = window.isIdle(now), color: NSColor = idle ? readable(.systemGreen) : row.isStale ? .tertiaryLabelColor : shown >= 80 ? tint(shown) : .labelColor
        text("\(Int(shown.rounded()))%", percent, y + 1.5, 11.5, .semibold, color, alignRight: true)
        if let time { text(time, right - 62, y + 2, 10, .regular, .secondaryLabelColor, alignRight: true) }
        let ending = window.isEnding(now)
        text(window.resetText(now), right, y + 2, 10.5, ending ? .semibold : .regular, ending ? readable(.systemPurple) : .secondaryLabelColor, alignRight: true)
    }

    // MARK: Interaction

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateToolTips()
    }

    private func updateToolTips() {
        removeAllToolTips()
        tooltipWindows.removeAll(keepingCapacity: true)
        guard window != nil else { return }
        if showsTokens { addToolTip(tokensButton, owner: self, userData: nil) }
        for target in resetTargets {
            let tag = addToolTip(target.frame, owner: self, userData: nil)
            tooltipWindows[tag] = target.window
        }
    }

    func view(_ view: NSView, stringForToolTip tag: NSView.ToolTipTag, point: NSPoint, userData data: UnsafeMutableRawPointer?) -> String {
        if let window = tooltipWindows[tag] { return window.resetDetail(Date()) ?? "" }
        return showsTokens ? tokensLabel : ""
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        if showsTokens { addCursorRect(tokensButton, cursor: .pointingHand) }
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if menuButton.contains(point) { onMenu?(self, NSPoint(x: menuButton.minX, y: menuButton.maxY + 4)) }
        else if refreshButton.contains(point) { onRefresh() }
        else if let addButton, addButton.contains(point) { onAdd(self, NSPoint(x: addButton.minX, y: addButton.maxY)) }
        else if showsTokens, tokensButton.contains(point) { onTokens() }
        else if let section = sections.first(where: { point.y >= $0.y && point.y < $0.y + Self.product }) { toggle(section.provider) }
    }
    private func toggle(_ provider: Provider) {
        if expanded.remove(provider) == nil { expanded.insert(provider) }
        onResize()
    }

    // MARK: Accessibility

    override func accessibilityChildren() -> [Any]? {
        let refresh = button(L("Refresh", "刷新"), refreshButton) { [weak self] in self?.onRefresh() }
        let tokens = showsTokens ? [button(tokensLabel, tokensButton) { [weak self] in self?.onTokens() }] : []
        let add = addButton.map { frame in [button(L("Add a tool", "手动添加"), frame) { [weak self] in if let self { onAdd(self, NSPoint(x: frame.minX, y: frame.maxY)) } }] } ?? []
        return tokens + [refresh, accessibilityMenuButton()] + add + sections.map { section in
            let open = expanded.contains(section.provider)
            let element = button(section.provider.name + (open ? L(", expanded", "，已展开") : L(", collapsed", "，已折叠")), NSRect(x: 0, y: section.y, width: bounds.width, height: section.height)) { [weak self] in self?.toggle(section.provider) }
            element.setAccessibilityValue(section.rows.map { row in
                let now = Date()
                let windows = (row.reading?.windows ?? []).map { window -> String in
                    guard let used = window.current(now) else { return window.label + " " + window.unlimitedText }
                    return "\(Int(used.rounded()))%, " + (window.resetDetail(now) ?? window.label + " " + window.resetText(now))
                }
                return ([row.name] + (windows.isEmpty ? [row.error?.text ?? L("No data", "无数据")] : windows)).joined(separator: " ")
            }.joined(separator: "；"))
            return element
        }
    }
}
