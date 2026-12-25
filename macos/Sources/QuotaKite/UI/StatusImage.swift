import AppKit

/// 菜单栏图像：几根竖条加一个百分比。只有最紧张的那根会变色，数字说的就是它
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

    /// 画出来的竖条：最多 4 根，取用得最多的，保持产品顺序
    var visible: [Bar] {
        let kept = Set(bars.sorted { $0.used > $1.used }.prefix(4).map(\.provider))
        return bars.filter { kept.contains($0.provider) }
    }

    func image() -> NSImage {
        let isTemplate = update == nil && (top?.used ?? 0) < 80
        // 模板图由系统着色；有颜色时自己跟随菜单栏深浅
        let base: NSColor = isTemplate ? .black : .labelColor
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        // 没有任何数据时只画三根空槽
        let text = bars.isEmpty ? nil : NSAttributedString(string: top.map { "\($0.used)%" } ?? "—", attributes: [.font: font, .foregroundColor: base])
        let slots: [Bar?] = bars.isEmpty ? [nil, nil, nil] : visible
        // 都用整数点，边缘才清楚
        let barWidth: CGFloat = 3, step: CGFloat = 5, height: CGFloat = 18, track: CGFloat = 14, dot: CGFloat = 5
        let textX = CGFloat(slots.count) * step - (step - barWidth) + 5
        let contentWidth = text.map { ceil(textX + $0.size().width) } ?? textX - 5
        let size = NSSize(width: contentWidth + (update == nil ? 0 : dot + 2), height: height)
        let top = top, hasUpdate = update != nil
        let image = NSImage(size: size, flipped: false) { _ in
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
            // 数字按字高居中，和竖条对齐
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
