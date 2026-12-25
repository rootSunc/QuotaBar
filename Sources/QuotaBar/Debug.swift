import AppKit

/// 调试用：`--once` 查询一次并打印（邮箱打码）；`--png <目录>` 导出菜单栏和面板（折叠、展开）的图片，加 `--demo` 用示例数据
enum Debug {
    static func run(_ arguments: [String]) {
        if let index = arguments.firstIndex(of: "--png"), index + 1 < arguments.count {
            render(arguments.contains("--demo") ? demo : query(quiet: true), to: arguments[index + 1])
        } else { _ = query(quiet: false) }
    }

    static func log(_ rows: [Row]) {
        let text = rows.map { row in "\(row.account.provider.abbreviation)[\(row.account.id.prefix(6))]" + (row.reading?.windows.map { $0.used.map { "\(Int($0.rounded()))" } ?? "-" }.joined(separator: "/") ?? row.error ?? "?") }
        print(String(format: "%.2f", Date().timeIntervalSince1970), text.joined(separator: " "), "top", tightest(rows).map { "\($0.provider.abbreviation)\(Int($0.used.rounded()))" } ?? "-")
    }

    private static func query(quiet: Bool) -> [Row] {
        let settings = Settings.load()
        return Provider.allCases.flatMap { provider -> [Row] in
            let source = sources[provider]!, accounts = source.discover(settings)
            if accounts.isEmpty, !quiet { print("\(provider.name)：未登录") }
            return accounts.map { account in
                let start = Date()
                var reading = source.local(account, settings, changed: nil), error: String?, origin = "本地"
                if reading.map({ -$0.at.timeIntervalSinceNow > source.maxAge }) ?? true {
                    switch source.remote(account) {
                    case .ok(let new): reading = new; origin = "查询"
                    case .failed(let message, _): error = message
                    }
                }
                if !quiet {
                    let windows = (reading?.windows ?? []).map { "\($0.label)=\($0.used.map { String(format: "%.1f%%", $0) } ?? $0.note ?? "-")" }.joined(separator: " ")
                    print("\(provider.name) [\(account.label.prefix(2))***\(account.isCurrent ? "，当前" : "")] \(reading?.plan ?? "-") \(windows) \(reading.map { ago($0.at) } ?? "无数据") \(origin) \(String(format: "%.2fs", -start.timeIntervalSinceNow)) \(error ?? "")")
                }
                return Row(account: account, name: settings.names[account.key] ?? account.label, inMenuBar: account.isCurrent, reading: reading, error: error,
                           isStale: reading.map { -$0.at.timeIntervalSinceNow > source.maxAge + 600 } ?? false)
            }
        }
    }

    private static var demo: [Row] {
        func row(_ provider: Provider, _ name: String, _ plan: String?, _ windows: [(String, Double?, Double)], current: Bool = true, minutes: Double = 1, error: String? = nil, stale: Bool = false) -> Row {
            let list = windows.map { Window(label: $0.0, used: $0.1, resetsAt: Date(timeIntervalSinceNow: $0.2 * 3600), note: $0.1 == nil ? "不限量 · 已用 50 credits" : nil) }
            return Row(account: Account(provider: provider, id: name, label: name, home: nil, isCurrent: current), name: name, inMenuBar: current,
                       reading: list.isEmpty ? nil : Reading(windows: list, at: Date(timeIntervalSinceNow: -minutes * 60), plan: plan), error: error, isStale: stale)
        }
        return [
            row(.claude, "work@example.com", "Team", [("5 小时", 48, 2.4), ("每周", 65, 73)], minutes: 0),
            row(.claude, "a.very.long.personal.address@example.com", "Pro", [("5 小时", 4, 4.1), ("每周", 33, 120)], current: false, minutes: 130),
            row(.claude, "third@example.com", nil, [], current: false, error: "查询失败，可能需要重新登录"),
            row(.codex, "me@example.com", "Pro", [("5 小时", 35, 0.7), ("每周", 85, 60)]),
            row(.cursor, "me@example.com", "Pro", [("每周", 70, 90), ("每月", 0, 400)], minutes: 95, error: "网络不可用", stale: true),
            row(.antigravity, "默认账户", nil, [("Gemini 5 小时", 20, 3), ("Gemini 每周", 96, 50), ("Claude/GPT 5 小时", 40, -1), ("Claude/GPT 每周", 0, 168)]),
            row(.copilot, "octocat", "Business", [("每月", nil, 170)], minutes: 20),
        ]
    }

    private static func render(_ rows: [Row], to folder: String) {
        for (name, appearance, color) in [("light", NSAppearance.Name.aqua, NSColor(white: 0.965, alpha: 1)), ("dark", .darkAqua, NSColor(white: 0.155, alpha: 1))] {
            let write = { (bitmap: NSBitmapImageRep?, file: String) in
                try? bitmap?.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder + "/\(file)-\(name).png"))
            }
            // 菜单栏图像，放大 4 倍；模板图在这里按菜单栏的深浅着色
            let status = StatusImage(rows).image(), size = status.size
            if let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width + 16) * 4, pixelsHigh: Int(size.height + 4) * 4, bitsPerSample: 8, samplesPerPixel: 4,
                                             hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) {
                bitmap.size = NSSize(width: size.width + 16, height: size.height + 4)
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
                NSAppearance(named: appearance)?.performAsCurrentDrawingAppearance {
                    let frame = NSRect(origin: NSPoint(x: 8, y: 2), size: size)
                    status.draw(in: frame)
                    if status.isTemplate { NSColor.labelColor.setFill(); frame.fill(using: .sourceIn) }
                    color.setFill()
                    NSRect(origin: .zero, size: bitmap.size).fill(using: .destinationOver)
                }
                NSGraphicsContext.restoreGraphicsState()
                write(bitmap, "menubar")
            }
            for open in [false, true] {
                let view = QuotaView()
                view.rows = rows
                view.expanded = open ? Set(Provider.allCases) : []
                view.frame = NSRect(x: 0, y: 0, width: QuotaView.width, height: view.contentHeight)
                view.appearance = NSAppearance(named: appearance)
                view.background = color
                write(view.render(scale: 2), open ? "panel-expanded" : "panel")
            }
        }
    }
}
