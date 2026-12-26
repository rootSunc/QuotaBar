// Compose the README artwork, social previews and demos from the app's sample exports.
import AppKit

// The optional last three arguments select the locale, theme and frame format for FFmpeg.
guard [4, 7].contains(CommandLine.arguments.count) else {
    FileHandle.standardError.write(Data("Usage: images <samples> <language> <output> [<locale> <light|dark> <gif|video>]\n".utf8))
    exit(1)
}
let animation = Array(CommandLine.arguments.dropFirst(4))
let input = CommandLine.arguments[1], language = CommandLine.arguments[2], output = CommandLine.arguments[3]
let headlines: [(locale: String, title: String, subtitle: String)] = language == "zh" ? [
    ("zh", "各家 AI 额度，\n一眼看清。", "哪些工具快用完了？\n哪些还有余量，却快重置了？"),
] : [
    ("en", "Every AI quota,\nat a glance.", "See which tools are running low\nand when your limits reset."),
    ("ja", "AI の利用枠を\nひと目で。", "上限に近いツールも、リセットまでの\n残り時間もすぐにわかります。"),
    ("ko", "AI 사용 한도를\n한눈에.", "한도에 가까운 도구와 다음 초기화까지\n남은 시간을 확인하세요."),
    ("es", "Tus cuotas de IA,\nde un vistazo.", "Consulta cuánto te queda y cuándo\nse reinicia cada cuota."),
]

func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

func load(_ path: String) throws -> CGImage {
    let data = try Data(contentsOf: URL(fileURLWithPath: path))
    guard let image = NSBitmapImageRep(data: data)?.cgImage else { throw CocoaError(.fileReadCorruptFile) }
    return image
}

// A layered landscape leaves the upper left clear for localized copy.
func sky(_ context: CGContext, width: CGFloat, height: CGFloat, dark: Bool, hero: Bool) {
    let colors = dark ? [0xf8a884, 0x524c77, 0x203254, 0x111d39] : [0xffc28e, 0xffebce, 0xd7eff9, 0xaed8f7]
    let positions: [CGFloat] = [0, 0.26, 0.59, 1]
    let gradient = NSGradient(colors: colors.map { color($0) }, atLocations: positions, colorSpace: .sRGB)!
    gradient.draw(from: .zero, to: NSPoint(x: 0, y: height), options: [])
    if dark {
        for i in 1...75 {
            let x = width * CGFloat((i * 733) % 991) / 991, y = height * (0.32 + CGFloat((i * i * 19) % 647) / 950)
            let radius: CGFloat = i.isMultiple(of: 5) ? 2 : 1
            color(0xffffff, 0.15 + CGFloat(i % 6) * 0.07).setFill()
            NSBezierPath(ovalIn: NSRect(x: x, y: y, width: radius, height: radius)).fill()
        }
    }
    context.saveGState()
    let scale = width / 1640
    context.scaleBy(x: scale, y: scale)
    if hero {
        let sun = NSRect(x: 575, y: 120, width: 168, height: 168)
        let glow = NSGradient(starting: color(0xffcb73, dark ? 0.36 : 0.60), ending: color(0xffd790, 0))!
        let center = NSPoint(x: sun.midX, y: sun.midY)
        glow.draw(fromCenter: center, radius: 0, toCenter: center, radius: 374, options: [])
        color(dark ? 0xffdfb8 : 0xfff9df).setFill()
        NSBezierPath(ovalIn: sun).fill()
    }

    // Fixed profiles keep the scenery aligned between themes and languages.
    let ridges: [[CGFloat]] = [
        [268, 248, 208, 185, 171, 148, 173, 153, 170, 212, 207, 220, 290, 235, 269, 300, 290],
        [225, 214, 174, 167, 130, 116, 130, 109, 145, 172, 137, 147, 167, 195, 234, 212, 238],
        [151, 141, 130, 109, 70, 67, 85, 100, 103, 119, 106, 157, 125, 134, 153, 173, 194],
        [108, 91, 56, 48, 28, 19, 34, 41, 69, 66, 94, 88, 78, 93, 120, 122, 128]
    ]
    let inks = dark ? [0x6a5878, 0x414268, 0x252f53, 0x121e3a] : [0x9dbdc3, 0x6f9fa9, 0x457a8c, 0x24586b]
    for (index, line) in ridges.enumerated() {
        let path = NSBezierPath()
        path.move(to: .zero)
        for x in stride(from: 0, through: 1640, by: 2) {
            let pos = CGFloat(x) / 1640 * CGFloat(line.count - 1), i = min(Int(pos), line.count - 2)
            let t = pos - CGFloat(i), d = CGFloat(x + index * 91)
            let ripple = 5 * sin(d / 23) + 2.6 * sin(d / 9) * cos(d / 38) + 1.8 * cos(d / 4.1) + sin(d * 3)
            path.line(to: NSPoint(x: CGFloat(x), y: line[i] + t * (line[i + 1] - line[i]) + ripple))
        }
        path.line(to: NSPoint(x: 1640, y: 0))
        path.close()
        NSGradient(starting: color(inks[index]), ending: color(inks[index]).blended(withFraction: 0.18, of: color(dark ? 0x735876 : 0xb7e6ea))!)!.draw(in: path, angle: -90)
        if hero && !dark && index == 0 { path.addClip() }
    }
    if hero && !dark {
        NSGradient(starting: color(0x102e43, 0.63), ending: color(0x102e43, 0))!
            .draw(from: .zero, to: NSPoint(x: 0, y: 205), options: [])
    }
    context.restoreGState()
}

func kite(_ context: CGContext, dark: Bool) {
    func face(_ points: [NSPoint], _ hex: Int) {
        let path = NSBezierPath()
        path.move(to: points[0])
        for point in points.dropFirst() { path.line(to: point) }
        path.close()
        color(hex).setFill()
        path.fill()
    }
    let string = NSBezierPath()
    string.move(to: NSPoint(x: -45, y: 307))
    string.curve(to: NSPoint(x: 310, y: 230), controlPoint1: NSPoint(x: 124, y: 417), controlPoint2: NSPoint(x: 180, y: 230))
    string.curve(to: NSPoint(x: 415, y: 258), controlPoint1: NSPoint(x: 347, y: 230), controlPoint2: NSPoint(x: 387, y: 233))
    color(dark ? 0xffdfaa : 0x395065, 0.8).setStroke()
    string.lineWidth = 2.5
    string.stroke()
    for (x, y, angle) in [(325.0, 230.0, 2.0), (372.0, 236.0, 14.0)] {
        context.saveGState()
        context.translateBy(x: x, y: y)
        context.rotate(by: angle * .pi / 180)
        face([.init(x: -10, y: 11), .init(x: 10, y: 11), .zero], 0xff9429)
        face([.init(x: -10, y: -11), .init(x: 10, y: -11), .zero], 0xef5924)
        context.restoreGState()
    }
    let tip = NSPoint(x: 493, y: 390), left = NSPoint(x: 401, y: 374)
    let right = NSPoint(x: 526, y: 301), bottom = NSPoint(x: 415, y: 258), center = NSPoint(x: 463, y: 338)
    face([tip, right, bottom, left], 0xff8521)
    face([tip, left, center], 0xffba39)
    face([tip, center, right], 0xff7025)
    face([center, left, bottom], 0xff9322)
    face([center, bottom, right], 0xe94b24)
}

let icon = try load(output + "/icon.png")

// Keep the mark on the dark foreground ridge in both color schemes.
func brand(_ context: CGContext) {
    context.saveGState()
    defer { context.restoreGState() }
    context.setShadow(offset: CGSize(width: 0, height: -2), blur: 8, color: color(0x051932, 0.6).cgColor)
    context.draw(icon, in: NSRect(x: 78, y: 43, width: 94, height: 94))
    let name = NSAttributedString(string: "QuotaKite", attributes: [
        .font: NSFont.systemFont(ofSize: 50, weight: .bold), .foregroundColor: NSColor.white
    ])
    name.draw(at: NSPoint(x: 186, y: 90 - name.size().height / 2))
}

for theme in ["light", "dark"] {
    if !animation.isEmpty && animation[1] != theme { continue }
    let dark = theme == "dark"
    let ink = color(dark ? 0xf6faff : 0x122c42)
    let panel = try load("\(input)/panel-\(theme).png")

    func canvas(_ width: Int, _ height: Int, _ name: String, locale: String = language, draw: (CGContext) -> Void) throws {
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                      isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!.retagging(with: .sRGB)!
        let context = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        context.imageInterpolation = .high
        let social = name.hasPrefix("social-preview")
        if !social { NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: width, height: height), xRadius: 32, yRadius: 32).addClip() }
        sky(context.cgContext, width: CGFloat(width), height: CGFloat(height), dark: dark, hero: social || name == "hero")
        if social || name == "hero" {
            context.cgContext.saveGState()
            let scale = CGFloat(width) / 1640
            context.cgContext.scaleBy(x: scale, y: scale)
            kite(context.cgContext, dark: dark)
            brand(context.cgContext)
            context.cgContext.restoreGState()
        }
        draw(context.cgContext)
        let file = social ? name : "\(name)-\(locale)-\(theme)"
        try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(output)/\(file).png"))
    }

    func container(_ frame: NSRect, _ context: CGContext, radius: CGFloat = 26, draw: () -> Void) {
        let path = NSBezierPath(roundedRect: frame, xRadius: radius, yRadius: radius)
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -14), blur: 40, color: color(0x00132c, dark ? 0.55 : 0.24).cgColor)
        color(dark ? 0x282828 : 0xf6f6f6).setFill()
        path.fill()
        context.restoreGState()
        context.saveGState()
        path.addClip()
        draw()
        color(0xffffff, dark ? 0.18 : 0.8).setStroke()
        path.lineWidth = 3
        path.stroke()
        context.restoreGState()
    }

    func card(_ image: CGImage, _ frame: NSRect, _ context: CGContext, padding: CGFloat = 0) {
        container(frame, context) {
            context.draw(image, in: frame.insetBy(dx: 0, dy: padding))
        }
    }

    func text(_ string: String, x: CGFloat, top: CGFloat, size: CGFloat, weight: NSFont.Weight, width: CGFloat, lineHeight: CGFloat, opacity: CGFloat = 1) {
        let lines = string.split(separator: "\n").map(String.init)
        func label(_ line: String, size: CGFloat) -> NSAttributedString {
            NSAttributedString(string: line, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: ink.withAlphaComponent(opacity)])
        }
        let maxWidth = lines.map { label($0, size: size).size().width }.max()!
        let fontSize = min(size, size * width / maxWidth)
        for (index, line) in lines.enumerated() {
            let type = label(line, size: fontSize)
            type.draw(at: NSPoint(x: x, y: top - type.size().height - CGFloat(index) * lineHeight))
        }
    }

    func headline(_ title: String, _ subtitle: String, top: CGFloat, opacity: CGFloat = 1) {
        text(title, x: 86, top: top, size: 96, weight: .bold, width: 695, lineHeight: 106)
        text(subtitle, x: 90, top: top - 246, size: 37, weight: .medium, width: 670, lineHeight: 49, opacity: 0.85 * opacity)
    }

    // Stream the same 15-second loop to the GIF and video encoders, before compression.
    func animate(locale: String, title: String, subtitle: String, video: Bool) throws {
        let messages = [
            "en": ["Expand a tool to compare your\nwork and personal accounts.", "Compare token usage by tool\nand see the 14-day trend."],
            "zh": ["点开工具，分别查看工作账户\n和个人账户的额度。", "对比各工具的 Token 用量，\n查看近 14 天的变化。"],
            "ja": ["ツールを開いて、仕事用と個人用の\nアカウントの利用枠を比較できます。", "ツールごとのトークン使用量と\n過去 14 日間の推移を確認できます。"],
            "ko": ["도구를 펼쳐 업무용 계정과 개인용\n계정의 사용량을 비교하세요.", "도구별 토큰 사용량과 최근 14일간의\n추이를 확인하세요."],
            "es": ["Despliega una herramienta y compara\ntu cuenta personal y la de trabajo.", "Compara el consumo de tokens por\nherramienta en los últimos 14 días."]
        ]
        let captions = [subtitle] + messages[locale]!
        let expanded = try load("\(input)/panel-expanded-\(theme).png")
        let tokens = try load("\(input)/tokens-\(theme).png")
        let menu = try load("\(input)/menubar-\(theme).png")
        let (width, height, fps) = video ? (1920, 1080, 30) : (1148, 616, 15)
        let scale = CGFloat(width) / 1640, h = CGFloat(height) / scale
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.scaleBy(x: scale, y: scale)
        context.interpolationQuality = .high
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        sky(context, width: 1640, height: h, dark: dark, hero: true)
        brand(context)
        let top = h - 79
        let panelTop = (h + 680) / 2
        let status = NSRect(x: 1120, y: panelTop + 14, width: 160, height: 53)
        container(status, context, radius: 14) { context.draw(menu, in: status) }
        let background = context.makeImage()!
        let clicks: [CGFloat] = [4.6, 9.47, 14.47]

        func ease(_ value: CGFloat) -> CGFloat {
            let t = min(1, max(0, value))
            return t * t * (3 - 2 * t)
        }

        func drawPanel(_ time: CGFloat) {
            let progress = clicks.map { ease((time - $0) / 0.46) }
            let open = progress[0] - progress[2], chart = progress[1] - progress[2]
            func rect(_ offset: CGFloat, _ height: CGFloat) -> NSRect {
                NSRect(x: 840, y: panelTop - offset - height, width: 720, height: height)
            }
            container(rect(0, 724 - 40 * open + 80 * chart), context) {
                if chart < 1 {
                    context.saveGState()
                    context.translateBy(x: -144 * chart, y: 0)
                    context.draw(panel, in: rect(272 * open, 724))
                    if open > 0 {
                        // Reveal only Claude's two accounts and move the collapsed rows below them.
                        context.clip(to: rect(0, 196 + 272 * open))
                        context.draw(expanded, in: rect(0, CGFloat(expanded.height)))
                    }
                    context.restoreGState()
                }
                if chart > 0 {
                    context.draw(tokens, in: rect(0, CGFloat(tokens.height)).offsetBy(dx: 720 * (1 - chart), dy: 0))
                }
            }
        }

        func pointer(_ elapsed: CGFloat, x: CGFloat, y: CGFloat) {
            guard elapsed > -0.88 && elapsed < 0.49 else { return }
            let approach = ease((elapsed + 0.88) / 0.76), leave = ease((elapsed - 0.09) / 0.4)
            context.saveGState()
            defer { context.restoreGState() }
            context.translateBy(x: 840 + x + (x < 100 ? 132 : -132) * (1 - approach) - 20 * leave,
                                y: panelTop - y - 100 * (1 - approach) - 36 * leave + 12 * sin(approach * .pi))
            context.setAlpha(ease((elapsed + 0.88) / 0.24) * (1 - leave))
            if elapsed > -0.07 && elapsed < 0.38 {
                let p = (elapsed + 0.07) / 0.45, r = 12 + 26 * ease(p)
                color(0xffa531, 1 - p).setStroke()
                let ring = NSBezierPath(ovalIn: NSRect(x: -r, y: -r, width: 2 * r, height: 2 * r))
                ring.lineWidth = 3
                ring.stroke()
            }
            let size = 1 - 0.15 * exp(-pow(elapsed / 0.08, 2))
            context.scaleBy(x: size, y: size)
            let arrow = NSBezierPath()
            arrow.move(to: .zero)
            for (dx, dy) in [(0, 33), (8, 25), (15, 39), (21, 36), (14, 22), (26, 22)] {
                arrow.line(to: NSPoint(x: dx, y: -dy))
            }
            arrow.close()
            arrow.lineWidth = 2.6
            arrow.lineJoinStyle = .round
            NSColor.black.setFill()
            arrow.fill()
            NSColor.white.setStroke()
            arrow.stroke()
        }

        for frame in 0..<(15 * fps) {
            autoreleasepool {
                let time = CGFloat(frame) / CGFloat(fps), phase = time * 2 * .pi / 15
                context.draw(background, in: CGRect(x: 0, y: 0, width: 1640, height: h))
                context.saveGState()
                context.translateBy(x: 415 + 20 * sin(2 * phase), y: 255 + 14 * sin(3 * phase))
                context.rotate(by: 0.066 * cos(3 * phase) - 0.044 * sin(2 * phase))
                context.translateBy(x: -415, y: -258)
                kite(context, dark: dark)
                context.restoreGState()

                let scene = clicks.filter { time >= $0 }.count % captions.count
                let distance = clicks.map { abs(time - $0) }.min()!
                headline(title, captions[scene], top: top, opacity: ease(distance / 0.25))
                drawPanel(time)
                pointer(time - clicks[0], x: 678, y: 142)
                pointer(time - clicks[1], x: 558, y: 44)
                pointer(time - clicks[2], x: 39, y: 46)
                FileHandle.standardOutput.write(Data(bytesNoCopy: context.data!, count: width * height * 4, deallocator: .none))
            }
        }
    }

    if !animation.isEmpty {
        guard let copy = headlines.first(where: { $0.locale == animation[0] }) else { throw CocoaError(.fileReadUnknown) }
        try animate(locale: copy.locale, title: copy.title, subtitle: copy.subtitle, video: animation[2] == "video")
        continue
    }

    for (locale, title, subtitle) in headlines {
        try canvas(1640, 880, "hero", locale: locale) { context in
            card(panel, NSRect(x: 840, y: (880 - panel.height) / 2, width: panel.width, height: panel.height), context)
            headline(title, subtitle, top: 801)
        }
        guard dark && locale == language else { continue }
        try canvas(1280, 640, locale == "en" ? "social-preview" : "social-preview-zh") { context in
            let width = 522 * CGFloat(panel.width) / CGFloat(panel.height)
            card(panel, NSRect(x: 1220 - width, y: 59, width: width, height: 522), context)
            context.scaleBy(x: 1280 / 1640, y: 1280 / 1640)
            headline(title, subtitle, top: 759)
        }
    }

    // Crop at the divider after the first two expanded tools.
    let open = try load("\(input)/panel-expanded-\(theme).png")
    let accounts = open.cropping(to: CGRect(x: 0, y: 0, width: open.width, height: 708))!
    try canvas(840, 864, "accounts") { context in
        card(accounts, NSRect(x: 48, y: 50, width: 744, height: 764), context, padding: 16)
    }

    if let folder = ProcessInfo.processInfo.environment["WINDOWS_SCREENSHOTS"] {
        let tokens = try load("\(folder)/\(language)/tokens-\(theme).png")
        // Include all five provider rows and stop before the export's footnotes.
        let chart = tokens.cropping(to: CGRect(x: 0, y: 0, width: tokens.width, height: 764))!
        // Older Windows exports used gray initials. Use the same artwork and positions as TokenView.
        let sample = NSBitmapImageRep(cgImage: chart)
        let providers = ["claude", "openai", "cursor", "kimi", "workBuddy"]
        let icons = try providers.map { try load("Sources/QuotaKite/ProviderIcons/\($0).png") }
        try canvas(840, 864, "windows") { context in
            card(chart, NSRect(x: 48, y: 50, width: 744, height: 764), context)
            for (index, icon) in icons.enumerated() {
                let top = 452 + 64 * index
                var pixel = [Int](repeating: 0, count: sample.samplesPerPixel)
                sample.getPixel(&pixel, atX: 42, y: top + 8)
                guard pixel.starts(with: [108, 108, 112]) else { continue }
                let frame = NSRect(x: 80, y: 814 - top - 44, width: 44, height: 44)
                color(dark ? 0x272729 : 0xf7f7f8).setFill()
                frame.fill()
                context.draw(icon, in: frame)
            }
        }
    }
}
