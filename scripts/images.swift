// 用示例数据的导出图合成 README 配图：swift scripts/images.swift <导出目录> <输出前缀>
import AppKit

let folder = CommandLine.arguments[1], prefix = CommandLine.arguments[2]
for theme in ["light", "dark"] {
    func load(_ name: String) -> CGImage { NSBitmapImageRep(data: FileManager.default.contents(atPath: "\(folder)/\(name)-\(theme).png")!)!.cgImage! }
    let bar = load("menubar"), folded = load("panel"), open = load("panel-expanded")
    // 展开图只取前两个产品，到分隔线为止
    let shownHeight = min(open.height, 709)
    let width = 1640, height = shownHeight + 260
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.current = context
    let dark = theme == "dark"
    let back = NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: width, height: height), xRadius: 32, yRadius: 32)
    (dark ? NSGradient(starting: NSColor(srgbRed: 0.10, green: 0.11, blue: 0.20, alpha: 1), ending: NSColor(srgbRed: 0.24, green: 0.17, blue: 0.34, alpha: 1))
          : NSGradient(starting: NSColor(srgbRed: 0.80, green: 0.87, blue: 0.98, alpha: 1), ending: NSColor(srgbRed: 0.94, green: 0.86, blue: 0.95, alpha: 1)))!.draw(in: back, angle: -60)
    func card(_ image: CGImage, _ frame: NSRect, _ radius: CGFloat) {
        let path = NSBezierPath(roundedRect: frame, xRadius: radius, yRadius: radius)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowBlurRadius = 36
        shadow.shadowOffset = NSSize(width: 0, height: -10)
        shadow.shadowColor = NSColor.black.withAlphaComponent(dark ? 0.5 : 0.22)
        shadow.set()
        NSColor(white: dark ? 0.155 : 0.965, alpha: 1).setFill()
        path.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGraphicsContext.saveGraphicsState()
        path.addClip()
        context.cgContext.draw(image, in: frame)
        NSGraphicsContext.restoreGraphicsState()
    }
    let barSize = NSSize(width: bar.width, height: bar.height)
    card(bar, NSRect(x: CGFloat(width) / 2 - barSize.width / 2, y: CGFloat(height) - 60 - barSize.height, width: barSize.width, height: barSize.height), 18)
    let top = CGFloat(height) - 60 - barSize.height - 44
    card(folded, NSRect(x: 70, y: top - CGFloat(folded.height), width: CGFloat(folded.width), height: CGFloat(folded.height)), 28)
    let part = open.cropping(to: CGRect(x: 0, y: 0, width: open.width, height: shownHeight))!
    card(part, NSRect(x: width - 70 - part.width, y: Int(top) - part.height, width: part.width, height: part.height), 28)
    try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(prefix)-\(theme).png"))
}
