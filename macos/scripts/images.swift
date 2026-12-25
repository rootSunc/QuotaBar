// 把 App 导出的示例图合成 README 配图：swift scripts/images.swift <导出目录> <en|zh> <输出目录>
import AppKit

let input = CommandLine.arguments[1], language = CommandLine.arguments[2], output = CommandLine.arguments[3], chinese = language == "zh"

for theme in ["light", "dark"] {
    let dark = theme == "dark", ink = NSColor(white: dark ? 1 : 0.08, alpha: 1)
    func load(_ name: String) -> CGImage { NSBitmapImageRep(data: FileManager.default.contents(atPath: "\(input)/\(name)-\(theme).png")!)!.cgImage! }

    func canvas(_ width: Int, _ height: Int, _ name: String, _ draw: (CGContext) -> Void) throws {
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = context
        let back = NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: width, height: height), xRadius: 32, yRadius: 32)
        (dark ? NSGradient(starting: NSColor(srgbRed: 0.09, green: 0.10, blue: 0.17, alpha: 1), ending: NSColor(srgbRed: 0.24, green: 0.17, blue: 0.34, alpha: 1))
              : NSGradient(starting: NSColor(srgbRed: 0.82, green: 0.89, blue: 0.99, alpha: 1), ending: NSColor(srgbRed: 0.95, green: 0.87, blue: 0.95, alpha: 1)))!.draw(in: back, angle: -35)
        draw(context.cgContext)
        try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(output)/\(name)-\(language)-\(theme).png"))
    }
    func card(_ image: CGImage, _ frame: NSRect, _ context: CGContext) {
        let path = NSBezierPath(roundedRect: frame, xRadius: 26, yRadius: 26)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowBlurRadius = 40
        shadow.shadowOffset = NSSize(width: 0, height: -12)
        shadow.shadowColor = NSColor.black.withAlphaComponent(dark ? 0.55 : 0.2)
        shadow.set()
        NSColor(white: dark ? 0.155 : 0.965, alpha: 1).setFill()
        path.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGraphicsContext.saveGraphicsState()
        path.addClip()
        context.draw(image, in: frame)
        NSGraphicsContext.restoreGraphicsState()
    }
    func text(_ string: String, _ x: CGFloat, top: CGFloat, _ size: CGFloat, _ weight: NSFont.Weight, _ alpha: CGFloat = 1, width: CGFloat = 640) {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = size * 0.12
        let line = NSAttributedString(string: string, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: ink.withAlphaComponent(alpha), .paragraphStyle: style])
        let height = line.boundingRect(with: NSSize(width: width, height: 900), options: .usesLineFragmentOrigin).height
        line.draw(with: NSRect(x: x, y: top - height, width: width, height: height), options: .usesLineFragmentOrigin)
    }

    // 首图：左边一句话和菜单栏图标，右边折叠面板
    let panel = load("panel"), bar = load("menubar")
    try canvas(1640, panel.height + 160, "hero") { context in
        let height = CGFloat(panel.height + 160)
        card(panel, NSRect(x: 1640 - 80 - panel.width, y: 80, width: panel.width, height: panel.height), context)
        text(chinese ? "每个 AI 额度，\n一眼看清。" : "Every AI quota,\nat a glance.", 90, top: height - 120, 84, .bold)
        text(chinese ? "快用完时提醒你，快浪费时也提醒你。" : "Spot what's running out,\nand what's about to go to waste.", 92, top: height - (chinese ? 370 : 360), 34, .medium, 0.65)
        card(bar, NSRect(x: 92, y: 104, width: bar.width, height: bar.height), context)
    }

    // 展开的面板：前两个产品，到分隔线为止
    let open = load("panel-expanded"), shown = min(open.height, 709)
    let part = open.cropping(to: CGRect(x: 0, y: 0, width: open.width, height: shown))!
    try canvas(open.width + 160, shown + 120, "accounts") { context in
        card(part, NSRect(x: 80, y: 60, width: part.width, height: part.height), context)
    }
}
