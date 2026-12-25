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
        else if rows.contains(where: { $0.error != nil }) { tags.append(Tag(kind: .problem, text: L("Check failed", "查询失败"))) }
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

/// 整个面板只有这一个自绘视图
final class QuotaView: NSView {
    static let width: CGFloat = 360
    private static let margin: CGFloat = 16, header: CGFloat = 46, product: CGFloat = 52, line: CGFloat = 20, accountLine: CGFloat = 19, indent: CGFloat = 34

    var rows: [Row] = []
    var isLoaded = true
    var isRefreshing = false
    /// 展开的产品。每次打开面板都从全部折叠开始
    var expanded = Set<Provider>()
    /// 只在导出图片时使用
    var background: NSColor?
    var onMenu: ((NSView, NSPoint) -> Void)?
    var onRefresh: () -> Void = {}
    var onResize: () -> Void = {}
    private var icons: [Provider: NSImage] = [:]
    private var menuButton: NSRect { NSRect(x: Self.width - Self.margin - 22, y: 11, width: 26, height: 24) }
    private var refreshButton: NSRect { menuButton.offsetBy(dx: -28, dy: 0) }

    override var isFlipped: Bool { true }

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

    var contentHeight: CGFloat { sections.last.map { $0.y + $0.height + 4 } ?? Self.header + 44 }

    // MARK: 绘制

    // 先画成位图再交给图层。直接用 draw(_:) 时系统会启用 GPU 绘制，瞬间多占约 70MB 内存。
    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {
        let scale = window?.backingScaleFactor ?? 2
        layer?.contentsScale = scale
        layer?.contents = render(scale: scale)?.cgImage
    }
    override func viewDidChangeBackingProperties() { super.viewDidChangeBackingProperties(); needsDisplay = true }

    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); needsDisplay = true }

    func render(scale: CGFloat) -> NSBitmapImageRep? {
        guard bounds.width > 0, bounds.height > 0,
              let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(bounds.width * scale), pixelsHigh: Int(bounds.height * scale), bitsPerSample: 8, samplesPerPixel: 4,
                                            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)?.retagging(with: .sRGB) else { return nil }
        bitmap.size = bounds.size
        guard let context = NSGraphicsContext(bitmapImageRep: bitmap)?.cgContext else { return nil }
        context.translateBy(x: 0, y: bounds.height)
        context.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
        effectiveAppearance.performAsCurrentDrawingAppearance { autoreleasepool { drawContent() } }
        NSGraphicsContext.restoreGraphicsState()
        return bitmap
    }

    private func drawContent() {
        if let background { background.setFill(); bounds.fill() }
        let left = Self.margin, right = Self.width - Self.margin, sections = sections
        let titleWidth = text(L("AI Quotas", "AI 额度"), left, 14, 14, .semibold)
        text("•••", menuButton.midX + 9, 15, 11, .bold, .secondaryLabelColor, alignRight: true)
        symbol("arrow.clockwise", in: refreshButton, 12, isRefreshing ? .tertiaryLabelColor : .secondaryLabelColor)
        overview(from: left + titleWidth + 12, to: refreshButton.minX - 4)
        if sections.isEmpty { text(isLoaded ? L("No signed-in tools found. Add one from the ••• menu.", "没有找到已登录的服务，可从右上角菜单添加") : L("Loading…", "正在读取…"), left, Self.header + 8, 12, .regular, .secondaryLabelColor) }

        for section in sections {
            NSColor.separatorColor.setFill()
            NSRect(x: left, y: section.y, width: right - left, height: 0.5).fill()
            drawProduct(section, left, right)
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
                for window in windows { draw(window, row, y, right); y += Self.line }
            }
        }
    }

    /// 顶部汇总，同时说明各颜色的含义
    private func overview(from x: CGFloat, to right: CGFloat) {
        if isRefreshing { text(L("Refreshing…", "刷新中…"), right, 16, 11, .regular, .secondaryLabelColor, alignRight: true); return }
        let windows = rows.flatMap { $0.reading?.windows ?? [] }
        let counts: [(String, Int, Summary.Kind)] = [("0%", windows.filter { $0.isIdle() }.count, .idle), (L("Resets soon", "快重置"), windows.filter { $0.isEnding() }.count, .ending),
                                                     (L("Low", "快用完"), windows.filter { $0.isHigh() }.count, .high)]
        var edge = right
        for (name, count, kind) in counts where count > 0 {
            edge -= text("\(name) \(count)", edge, 16, 11, .medium, .secondaryLabelColor, alignRight: true) + 9
            kind.color.setFill()
            NSBezierPath(ovalIn: NSRect(x: edge, y: 20, width: 6, height: 6)).fill()
            edge -= 10
        }
    }

    /// 产品行：名称和状态标签，右侧为最紧张的窗口
    private func drawProduct(_ section: Section, _ left: CGFloat, _ right: CGFloat) {
        let y = section.y, x = left + Self.indent, summary = Summary(section.rows), edge = right - 16
        icon(section.provider).draw(in: NSRect(x: left, y: y + 14, width: 24, height: 24), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        let nameWidth = text(section.provider.name, x, y + 9, 13, .semibold)
        if section.rows.count > 1 { text(L("\(section.rows.count) accounts", "\(section.rows.count) 个账户"), x + nameWidth + 6, y + 11, 10.5, .regular, .tertiaryLabelColor) }
        symbol(expanded.contains(section.provider) ? "chevron.down" : "chevron.right", in: NSRect(x: right - 9, y: y + 20, width: 10, height: 12), 9, .secondaryLabelColor)

        var detail: CGFloat = 0
        if let (window, used) = summary.headline {
            text("\(Int(used.rounded()))%", edge, y + 7, 15, .semibold, used >= 80 ? tint(used) : window.isIdle() ? .systemGreen : .labelColor, alignRight: true)
            detail = text(window.label + " · " + resetText(window), edge, y + 28, 10.5, .regular, .tertiaryLabelColor, alignRight: true, max: 160)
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

    /// 小字用的颜色：向正文颜色靠拢，浅色背景上也看得清
    private func readable(_ color: NSColor) -> NSColor { color.blended(withFraction: 0.35, of: .labelColor) ?? color }

    private func resetText(_ window: Window) -> String {
        window.isExpired() ? L("Reset", "已重置") : window.isNotStarted() ? L("Not started", "未开始") : window.resetsAt.map { countdown($0) } ?? "—"
    }

    private func symbol(_ name: String, in frame: NSRect, _ size: CGFloat, _ color: NSColor) {
        let style = NSImage.SymbolConfiguration(pointSize: size, weight: .semibold).applying(.init(paletteColors: [color]))
        guard let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(style) else { return }
        let side = image.size
        image.draw(in: NSRect(x: frame.midX - side.width / 2, y: frame.midY - side.height / 2, width: side.width, height: side.height),
                   from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }

    /// 左侧套餐和账户名，右侧数据时间或错误
    private func status(_ row: Row, from x: CGFloat, to right: CGFloat, y: CGFloat) {
        var used: CGFloat = 0
        if let reading = row.reading {
            let note = row.isStale ? ago(reading.at) + (row.error.map { L(", ", "，") + $0.text } ?? L(", may be outdated", "，可能已变")) : ago(reading.at)
            used = text(note, right, y, 10.5, .regular, row.isStale ? .systemOrange : .tertiaryLabelColor, alignRight: true, max: 170)
        }
        text([row.reading?.plan, row.name].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "), x, y, 11, .regular, .secondaryLabelColor, max: right - x - used - 8)
    }

    private func draw(_ window: Window, _ row: Row, _ y: CGFloat, _ right: CGFloat) {
        let x = Self.margin + Self.indent, bar = x + (row.account.provider == .antigravity ? 114 : 52), expired = window.isExpired()
        text(window.label, x, y + 2, 11, .regular, .secondaryLabelColor)
        guard let used = window.used else {
            text(window.unlimitedText, bar, y + 2, 11, .regular, .secondaryLabelColor, max: right - bar)
            return
        }
        let track = NSRect(x: bar, y: y + 6.5, width: right - 112 - bar, height: 5), shown = expired ? 0 : min(100, max(0, used))
        NSColor.labelColor.withAlphaComponent(0.1).setFill()
        NSBezierPath(roundedRect: track, xRadius: 2.5, yRadius: 2.5).fill()
        if shown > 0 {
            var fill = track
            fill.size.width = max(5, track.width * shown / 100)
            let color = tint(shown), strength: CGFloat = row.account.isCurrent && !row.isStale ? 1 : 0.6
            NSGradient(starting: color.withAlphaComponent(0.7 * strength), ending: color.withAlphaComponent(strength))?
                .draw(in: NSBezierPath(roundedRect: fill, xRadius: 2.5, yRadius: 2.5), angle: 0)
        }
        let idle = window.isIdle(), color: NSColor = idle ? readable(.systemGreen) : row.isStale ? .tertiaryLabelColor : shown >= 80 ? tint(shown) : .labelColor
        text("\(Int(shown.rounded()))%", right - 70, y + 1.5, 11.5, .semibold, color, alignRight: true)
        let ending = window.isEnding()
        text(expired ? L("Refresh", "待刷新") : resetText(window), right, y + 2, 10.5, ending ? .semibold : .regular, ending ? readable(.systemPurple) : .tertiaryLabelColor, alignRight: true)
    }

    @discardableResult
    private func text(_ string: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ weight: NSFont.Weight = .regular, _ color: NSColor = .labelColor,
                      alignRight: Bool = false, max limit: CGFloat = 400) -> CGFloat {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        let line = NSAttributedString(string: string, attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight), .foregroundColor: color, .paragraphStyle: style])
        let natural = line.size(), width = min(ceil(natural.width), limit)
        line.draw(with: NSRect(x: alignRight ? x - width : x, y: y, width: width, height: ceil(natural.height)), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
        return width
    }

    /// 取本机已装 App 的图标，缩成 44px 再缓存；没装就画首字母
    private func icon(_ provider: Provider) -> NSImage {
        if let cached = icons[provider] { return cached }
        let pixels = 44, side = NSRect(x: 0, y: 0, width: 22, height: 22)
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        bitmap.size = side.size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let names: [Provider: [String]] = [.claude: ["Claude"], .codex: ["Codex", "ChatGPT"], .cursor: ["Cursor"], .antigravity: ["Antigravity"]]
        if let app = names[provider]?.map({ "/Applications/\($0).app" }).first(where: { FileManager.default.fileExists(atPath: $0) }) {
            autoreleasepool { NSWorkspace.shared.icon(forFile: app).draw(in: side) }
        } else {
            NSColor(white: 0.42, alpha: 1).setFill()
            NSBezierPath(roundedRect: side.insetBy(dx: 2, dy: 2), xRadius: 4.5, yRadius: 4.5).fill()
            let letter = NSAttributedString(string: String(provider.name.prefix(1)), attributes: [.font: NSFont.systemFont(ofSize: 11, weight: .bold), .foregroundColor: NSColor.white])
            letter.draw(at: NSPoint(x: 11 - letter.size().width / 2, y: 11 - letter.size().height / 2))
        }
        NSGraphicsContext.restoreGraphicsState()
        let image = NSImage(size: side.size)
        image.addRepresentation(bitmap)
        icons[provider] = image
        return image
    }

    // MARK: 交互

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if menuButton.contains(point) { onMenu?(self, NSPoint(x: menuButton.minX, y: menuButton.maxY + 4)) }
        else if refreshButton.contains(point) { onRefresh() }
        else if let section = sections.first(where: { point.y >= $0.y && point.y < $0.y + Self.product }) { toggle(section.provider) }
    }
    private func toggle(_ provider: Provider) {
        if expanded.remove(provider) == nil { expanded.insert(provider) }
        onResize()
    }
    override func rightMouseDown(with event: NSEvent) { onMenu?(self, convert(event.locationInWindow, from: nil)) }

    // MARK: 旁白

    private final class Button: NSAccessibilityElement {
        var action: () -> Void = {}
        override func accessibilityPerformPress() -> Bool { action(); return true }
    }

    override func isAccessibilityElement() -> Bool { false }
    override func accessibilityChildren() -> [Any]? {
        func button(_ label: String, _ frame: NSRect, _ action: @escaping () -> Void) -> Button {
            let element = Button()
            element.setAccessibilityRole(.button)
            element.setAccessibilityLabel(label)
            element.setAccessibilityParent(self)
            element.setAccessibilityFrameInParentSpace(NSRect(x: frame.minX, y: bounds.height - frame.maxY, width: frame.width, height: frame.height))
            element.action = action
            return element
        }
        let refresh = button(L("Refresh", "刷新"), refreshButton) { [weak self] in self?.onRefresh() }
        let menu = button(L("Menu", "菜单"), menuButton) { [weak self] in if let self { onMenu?(self, NSPoint(x: menuButton.minX, y: menuButton.maxY + 4)) } }
        return [refresh, menu] + sections.map { section in
            let open = expanded.contains(section.provider)
            let element = button(section.provider.name + (open ? L(", expanded", "，已展开") : L(", collapsed", "，已折叠")), NSRect(x: 0, y: section.y, width: bounds.width, height: section.height)) { [weak self] in self?.toggle(section.provider) }
            element.setAccessibilityValue(section.rows.map { row in
                let windows = (row.reading?.windows ?? []).map { window in "\(window.label) \(window.current().map { "\(Int($0.rounded()))%，" + resetText(window) } ?? window.unlimitedText)" }
                return ([row.name] + (windows.isEmpty ? [row.error?.text ?? L("No data", "无数据")] : windows)).joined(separator: " ")
            }.joined(separator: "；"))
            return element
        }
    }
}
