import AppKit

func tint(_ used: Double) -> NSColor { used >= 95 ? .systemRed : used >= 80 ? .systemOrange : .controlAccentColor }

func countdown(_ date: Date, now: Date = Date()) -> String {
    let minutes = Int(date.timeIntervalSince(now) / 60)
    if minutes <= 0 { return "已重置" }
    if minutes >= 1440 { return "\(minutes / 1440) 天 \(minutes % 1440 / 60) 时" }
    return minutes >= 60 ? "\(minutes / 60) 时 \(minutes % 60) 分" : "\(minutes) 分"
}

func ago(_ date: Date, now: Date = Date()) -> String {
    let minutes = Int(now.timeIntervalSince(date) / 60)
    if minutes < 1 { return "刚刚" }
    return minutes < 60 ? "\(minutes) 分钟前" : minutes < 1440 ? "\(minutes / 60) 小时前" : "\(minutes / 1440) 天前"
}

/// 整个面板只有这一个自绘视图
final class QuotaView: NSView {
    static let width: CGFloat = 340
    private static let margin: CGFloat = 16, header: CGFloat = 46, line: CGFloat = 20, accountLine: CGFloat = 19, indent: CGFloat = 30

    var rows: [Row] = []
    var isLoaded = true
    /// 只在导出图片时使用
    var background: NSColor?
    var onMenu: ((NSView, NSPoint) -> Void)?
    private var icons: [Provider: NSImage] = [:]
    private var menuButton: NSRect { NSRect(x: Self.width - Self.margin - 20, y: 12, width: 24, height: 22) }

    override var isFlipped: Bool { true }

    private var groups: [(Provider, [Row])] {
        Provider.allCases.compactMap { provider in
            let list = rows.filter { $0.account.provider == provider }
            return list.isEmpty ? nil : (provider, list)
        }
    }

    var contentHeight: CGFloat {
        let groups = groups
        if groups.isEmpty { return Self.header + 44 }
        return groups.reduce(Self.header + 4) { total, group in
            let lines = group.1.reduce(CGFloat(0)) { $0 + (group.1.count > 1 ? Self.accountLine : 0) + CGFloat(max(1, $1.reading?.windows.count ?? 0)) * Self.line }
            return total + 10 + 26 + lines + CGFloat(group.1.count - 1) * 6 + 8
        }
    }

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
        let left = Self.margin, right = Self.width - Self.margin
        text("AI 额度", left, 14, 14, .semibold)
        text("•••", menuButton.midX + 9, 15, 11, .bold, .secondaryLabelColor, alignRight: true)
        if let top = tightest(rows) {
            text("最紧张  \(top.provider.name) \(Int(top.used.rounded()))%", right - 30, 16, 11, .medium, top.used >= 80 ? tint(top.used) : .secondaryLabelColor, alignRight: true)
        }
        let groups = groups
        if groups.isEmpty { text(isLoaded ? "没有找到已登录的服务，可从右上角菜单添加" : "正在读取…", left, Self.header + 8, 12, .regular, .secondaryLabelColor) }

        var y = Self.header
        for (provider, list) in groups {
            NSColor.separatorColor.setFill()
            NSRect(x: left, y: y, width: right - left, height: 0.5).fill()
            y += 10
            icon(provider).draw(in: NSRect(x: left, y: y, width: 22, height: 22), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            let nameWidth = text(provider.name, left + Self.indent, y + 3, 13, .semibold)
            if list.count == 1 { status(list[0], from: left + Self.indent + nameWidth + 6, to: right, y: y + 5) }
            y += 26
            for (index, row) in list.enumerated() {
                if index > 0 { y += 6 }
                if list.count > 1 {
                    if row.account.isCurrent {
                        NSColor.systemGreen.setFill()
                        NSBezierPath(ovalIn: NSRect(x: left + Self.indent, y: y + 5.5, width: 5, height: 5)).fill()
                    }
                    status(row, from: left + Self.indent + (row.account.isCurrent ? 9 : 0), to: right, y: y + 1)
                    y += Self.accountLine
                }
                let windows = row.reading?.windows ?? []
                if windows.isEmpty {
                    text(row.error ?? "正在读取…", left + Self.indent, y + 2, 11, .regular, .tertiaryLabelColor, max: right - left - Self.indent)
                    y += Self.line
                }
                for window in windows { draw(window, row, y, right); y += Self.line }
            }
            y += 8
        }
    }

    /// 左侧套餐和账户名，右侧数据时间或错误
    private func status(_ row: Row, from x: CGFloat, to right: CGFloat, y: CGFloat) {
        var used: CGFloat = 0
        if let reading = row.reading {
            let note = row.isStale ? ago(reading.at) + (row.error.map { "，" + $0 } ?? "，可能已变") : ago(reading.at)
            used = text(note, right, y, 10.5, .regular, row.isStale ? .systemOrange : .tertiaryLabelColor, alignRight: true, max: 170)
        }
        text([row.reading?.plan, row.name].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "), x, y, 11, .regular, .secondaryLabelColor, max: right - x - used - 8)
    }

    private func draw(_ window: Window, _ row: Row, _ y: CGFloat, _ right: CGFloat) {
        let x = Self.margin + Self.indent, bar = x + (row.account.provider == .antigravity ? 104 : 42), expired = window.isExpired()
        text(window.label, x, y + 2, 11, .regular, .secondaryLabelColor)
        guard let used = window.used else {
            text(window.note ?? "不限量", bar, y + 2, 11, .regular, .secondaryLabelColor, max: right - bar)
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
        let color: NSColor = row.isStale || expired ? .tertiaryLabelColor : shown >= 80 ? tint(shown) : .labelColor
        text(expired ? "—" : "\(Int(used.rounded()))%", right - 70, y + 1.5, 11.5, .semibold, color, alignRight: true)
        if let reset = window.resetsAt { text(countdown(reset), right, y + 2, 10.5, .regular, .tertiaryLabelColor, alignRight: true) }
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
        if menuButton.contains(convert(event.locationInWindow, from: nil)) { onMenu?(self, NSPoint(x: menuButton.minX, y: menuButton.maxY + 4)) }
    }
    override func rightMouseDown(with event: NSEvent) { onMenu?(self, convert(event.locationInWindow, from: nil)) }

    // MARK: 旁白

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .staticText }
    override func accessibilityValue() -> Any? {
        rows.map { row in
            let windows = (row.reading?.windows ?? []).map { "\($0.label) \($0.used.map { "\(Int($0.rounded()))%" } ?? $0.note ?? "不限量")" }
            return ([row.account.provider.name, row.name] + (windows.isEmpty ? [row.error ?? "无数据"] : windows)).joined(separator: " ")
        }.joined(separator: "；")
    }
}
