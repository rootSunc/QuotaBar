// Compose README images and the repository share card from sample exports.
import AppKit

let input = CommandLine.arguments[1], language = CommandLine.arguments[2], output = CommandLine.arguments[3]
let chinese = language == "zh"
// The app has two UI languages. The other READMEs show the English UI with localized headlines.
let headlines: [(locale: String, title: String, subtitle: String)] = chinese ? [
    ("zh", "各家 AI 额度，\n一眼看清。", "哪些快用完了？\n哪些还剩不少，却快重置了？"),
] : [
    ("en", "Every AI quota,\nat a glance.", "See what’s running low and what’s\nabout to reset with quota to spare."),
    ("ja", "AI の利用枠を\nひと目で。", "上限に近い枠も、使い切る前に\nリセットされそうな枠もわかります。"),
    ("ko", "AI 사용 한도를\n한눈에.", "한도가 얼마 안 남은 도구와\n곧 한도가 초기화될 도구를 확인하세요."),
    ("es", "Tus cuotas de IA,\nde un vistazo.", "Mira cuáles se agotan y cuáles se\nreinician con saldo por usar."),
]

for theme in ["light", "dark"] {
    let dark = theme == "dark", ink = NSColor(white: dark ? 1 : 0.08, alpha: 1)
    func load(_ name: String, from folder: String = input) -> CGImage { NSBitmapImageRep(data: FileManager.default.contents(atPath: "\(folder)/\(name)-\(theme).png")!)!.cgImage! }

    func canvas(_ width: Int, _ height: Int, _ name: String, locale: String = language, _ draw: (CGContext) -> Void) throws {
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = context
        let radius: CGFloat = name == "social-preview" ? 0 : 32
        let back = NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: width, height: height), xRadius: radius, yRadius: radius)
        (dark ? NSGradient(starting: NSColor(srgbRed: 0.09, green: 0.10, blue: 0.17, alpha: 1), ending: NSColor(srgbRed: 0.24, green: 0.17, blue: 0.34, alpha: 1))
              : NSGradient(starting: NSColor(srgbRed: 0.82, green: 0.89, blue: 0.99, alpha: 1), ending: NSColor(srgbRed: 0.95, green: 0.87, blue: 0.95, alpha: 1)))!.draw(in: back, angle: -35)
        draw(context.cgContext)
        let file = name == "social-preview" ? name : "\(name)-\(locale)-\(theme)"
        try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(output)/\(file).png"))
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

    // Keep the panel and menu bar at the same scale in every language.
    let panel = load("panel"), bar = load("menubar")
    if dark && language == "en" {
        let iconData = try Data(contentsOf: URL(fileURLWithPath: output + "/icon.png"))
        let icon = NSBitmapImageRep(data: iconData)!
        try canvas(1280, 640, "social-preview") { context in
            context.interpolationQuality = .high
            context.draw(icon.cgImage!, in: NSRect(x: 56, y: 478, width: 100, height: 100))
            text("QuotaKite", 169, top: 560, 50, .bold)
            text("Know your limits.\nUse them wisely.", 64, top: 425, 66, .bold)
            text("AI quotas and token usage\non macOS and Windows", 68, top: 202, 34, .medium, 0.78)
            let width = 520 * CGFloat(panel.width) / CGFloat(panel.height)
            card(panel, NSRect(x: 1220 - width, y: 60, width: width, height: 520), context)
        }
    }
    for (locale, title, subtitle) in headlines {
        try canvas(1640, panel.height + 160, "hero", locale: locale) { context in
            let height = CGFloat(panel.height + 160)
            card(panel, NSRect(x: 1640 - 80 - panel.width, y: 80, width: panel.width, height: panel.height), context)
            text(title, 90, top: height - 120, locale == "es" ? 76 : 84, .bold)
            text(subtitle, 92, top: height - 370, 34, .medium, 0.7)
            card(bar, NSRect(x: 92, y: 104, width: bar.width, height: bar.height), context)
        }
    }

    // Stop at the divider after the first two expanded tools.
    let open = load("panel-expanded"), shown = min(open.height, 709)
    let part = open.cropping(to: CGRect(x: 0, y: 0, width: open.width, height: shown))!
    try canvas(open.width + 160, shown + 120, "accounts") { context in
        card(part, NSRect(x: 80, y: 60, width: part.width, height: part.height), context)
    }

    // The Windows build exports the 14-day chart and a sheet with both tray states.
    if let folder = ProcessInfo.processInfo.environment["WINDOWS_SCREENSHOTS"] {
        let windows = "\(folder)/\(language)"
        let tokens = load("tokens", from: windows), tray = load("tray-32", from: windows)
        let chart = tokens.cropping(to: CGRect(x: 0, y: 0, width: tokens.width, height: 390))!
        try canvas(880, 829, "windows") { context in
            card(chart, NSRect(x: 68, y: 379, width: chart.width, height: chart.height), context)
            for (index, label) in (chinese ? ["托盘图标", "有新版本"] : ["Tray icon", "Update available"]).enumerated() {
                let side = tray.height, center = CGFloat(index == 0 ? 255 : 625)
                let icon = tray.cropping(to: CGRect(x: side * index, y: 0, width: side, height: side))!
                card(icon, NSRect(x: center - 60, y: 181, width: 120, height: 120), context)
                let width = (label as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 31, weight: .medium)]).width
                text(label, center - width / 2, top: 145, 31, .medium, 0.8)
            }
        }
    }
}
