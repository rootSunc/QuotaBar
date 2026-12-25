import AppKit

/// 菜单栏图像：每个产品一根竖条，右侧两行写最紧张的产品和百分比
struct StatusImage: Equatable {
    struct Bar: Equatable { var provider: Provider; var used: Int }
    var bars: [Bar]
    var top: Bar?
    /// 可更新到的版本；有的话在右上角画一个蓝点
    var update: String?

    init(_ rows: [Row], update: String? = nil, now: Date = Date()) {
        self.update = update
        bars = Provider.allCases.compactMap { provider in
            let windows = rows.filter { $0.inMenuBar && $0.account.provider == provider }.flatMap { $0.reading?.windows ?? [] }
            return windows.compactMap { $0.current(now) }.max().map { Bar(provider: provider, used: Int($0.rounded())) }
        }
        top = tightest(rows, now: now).map { Bar(provider: $0.provider, used: Int($0.used.rounded())) }
    }

    func image() -> NSImage {
        let isTemplate = update == nil && bars.allSatisfy { $0.used < 80 }
        func label(_ string: String, _ size: CGFloat, _ weight: NSFont.Weight, _ color: NSColor) -> NSAttributedString {
            NSAttributedString(string: string, attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight), .foregroundColor: color])
        }
        // 模板图由系统着色；有警示色时自己跟随菜单栏深浅
        let base: NSColor = isTemplate ? .black : .labelColor
        func color(_ used: Int) -> NSColor { used >= 80 ? tint(Double(used)) : base }
        let name = label(top?.provider.name ?? "AI", 8, .medium, base)
        let value = label(top.map { "\($0.used)%" } ?? "—", 11, .semibold, color(top?.used ?? 0))
        let barWidth: CGFloat = 4, step: CGFloat = 6.5, height: CGFloat = 20, track: CGFloat = 15
        let textX = bars.isEmpty ? 0 : CGFloat(bars.count) * step + 2
        let size = NSSize(width: ceil(textX + max(name.size().width, value.size().width)) + (update == nil ? 0 : 8), height: height)
        let bars = bars, hasUpdate = update != nil
        let image = NSImage(size: size, flipped: false) { _ in
            for (index, bar) in bars.enumerated() {
                let frame = NSRect(x: CGFloat(index) * step, y: (height - track) / 2, width: barWidth, height: track)
                let shape = NSBezierPath(roundedRect: frame, xRadius: 2, yRadius: 2)
                color(bar.used).withAlphaComponent(0.28).setFill()
                shape.fill()
                guard bar.used > 0 else { continue }
                NSGraphicsContext.saveGraphicsState()
                shape.addClip()
                color(bar.used).setFill()
                NSRect(x: frame.minX, y: frame.minY, width: barWidth, height: max(2, track * CGFloat(min(100, bar.used)) / 100)).fill()
                NSGraphicsContext.restoreGraphicsState()
            }
            name.draw(at: NSPoint(x: textX, y: 10.5))
            value.draw(at: NSPoint(x: textX, y: -1.5))
            if hasUpdate {
                NSColor.systemBlue.setFill()
                NSBezierPath(ovalIn: NSRect(x: size.width - 6, y: height - 8, width: 6, height: 6)).fill()
            }
            return true
        }
        image.isTemplate = isTemplate
        return image
    }

    var description: String {
        let usage = bars.isEmpty ? L("QuotaBar: no data yet", "QuotaBar：暂无数据") : L("Used: ", "已用额度：") + bars.map { "\($0.provider.name) \($0.used)%" }.joined(separator: L(", ", "，"))
        return [usage, update.map { L("QuotaBar \($0) is available", "QuotaBar \($0) 可以更新") }].compactMap { $0 }.joined(separator: "\n")
    }
}
