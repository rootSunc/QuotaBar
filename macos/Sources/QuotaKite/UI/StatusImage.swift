import AppKit

extension NSImage {
    static let quotaKiteLogo = Bundle.main.image(forResource: "AppIcon") ?? Bundle.module.image(forResource: "AppIcon")
}

/// Show the app icon until there are quotas to display.
struct StatusImage: Equatable {
    struct Bar: Equatable { var provider: Provider; var used: Int }
    var bars: [Bar]
    var top: Bar?
    /// Mark an available update with a blue dot.
    var update: String?

    init(_ rows: [Row], update: String? = nil, now: Date = Date()) {
        self.update = update
        bars = Provider.allCases.compactMap { provider in
            let windows = rows.filter { $0.inMenuBar && $0.account.provider == provider }.flatMap { $0.reading?.windows ?? [] }
            return windows.compactMap { $0.current(now) }.max().map { Bar(provider: provider, used: Int($0.rounded())) }
        }
        top = tightest(rows, now: now).map { Bar(provider: $0.provider, used: Int($0.used.rounded())) }
    }

    /// Keep up to four bars in provider order, prioritizing the highest usage.
    var visible: [Bar] {
        let kept = Set(bars.sorted { $0.used > $1.used }.prefix(4).map(\.provider))
        return bars.filter { kept.contains($0.provider) }
    }

    func image() -> NSImage {
        let logo = bars.isEmpty ? NSImage.quotaKiteLogo : nil
        let isTemplate = logo == nil && update == nil && (top?.used ?? 0) < 80
        // macOS tints template images. Colored images follow the current appearance.
        let base: NSColor = isTemplate ? .black : .labelColor
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        let text = bars.isEmpty ? nil : NSAttributedString(string: top.map { "\($0.used)%" } ?? "—", attributes: [.font: font, .foregroundColor: base])
        let slots: [Bar?] = bars.isEmpty && logo == nil ? [nil, nil, nil] : visible
        let barWidth: CGFloat = 3, step: CGFloat = 5, height: CGFloat = 18, track: CGFloat = 14, dot: CGFloat = 5
        let textX = CGFloat(slots.count) * step - (step - barWidth) + 5
        let contentWidth = logo != nil ? height : text.map { ceil(textX + $0.size().width) } ?? textX - 5
        let size = NSSize(width: contentWidth + (update == nil ? 0 : dot + 2), height: height)
        let top = top, hasUpdate = update != nil
        let image = NSImage(size: size, flipped: false) { _ in
            logo?.draw(in: NSRect(x: 0, y: 0, width: height, height: height))
            func capsule(_ index: Int, _ length: CGFloat) -> NSBezierPath {
                NSBezierPath(roundedRect: NSRect(x: CGFloat(index) * step, y: (height - track) / 2, width: barWidth, height: length), xRadius: barWidth / 2, yRadius: barWidth / 2)
            }
            for (index, bar) in slots.enumerated() {
                let color = bar.map { $0.used >= 80 && $0 == top ? tint(Double($0.used)) : base } ?? base
                color.withAlphaComponent(0.25).setFill()
                capsule(index, track).fill()
                guard let bar, bar.used > 0 else { continue }
                color.setFill()
                capsule(index, max(barWidth, track * CGFloat(min(100, bar.used)) / 100)).fill()
            }
            // Align the cap height of the percentage with the bars.
            text?.draw(at: NSPoint(x: textX, y: (height - font.capHeight) / 2 + font.descender))
            if hasUpdate {
                NSColor.systemBlue.setFill()
                NSBezierPath(ovalIn: NSRect(x: size.width - dot, y: (height + track) / 2 - dot, width: dot, height: dot)).fill()
            }
            return true
        }
        image.isTemplate = isTemplate
        return image
    }

    var description: String {
        let usage = bars.isEmpty ? L("QuotaKite: no data yet", "QuotaKite：暂无数据") : L("Used: ", "已用额度：") + bars.map { "\($0.provider.name) \($0.used)%" }.joined(separator: L(", ", "，"))
        let tight = top.map { L("Closest to its limit: \($0.provider.name) \($0.used)%", "最紧张：\($0.provider.name) \($0.used)%") }
        return [tight, usage, update.map { L("QuotaKite \($0) is available", "QuotaKite \($0) 可以更新") }].compactMap { $0 }.joined(separator: "\n")
    }
}
