import AppKit

/// Use `--once` to print masked readings, `--tokens` to recount tokens, or `--png <folder> [--demo] [--zh]` to export the menu bar and panels.
enum Debug {
    static func run(_ arguments: [String]) {
        if arguments.contains("--zh") { Language.current = .zh } else if arguments.contains("--png") { Language.current = .en }
        if let index = arguments.firstIndex(of: "--png"), index + 1 < arguments.count {
            let sample = arguments.contains("--demo")
            // Demo exports must use the bundled artwork even on a Mac with other apps installed.
            if sample {
                guard NSImage.quotaKiteLogo?.isValid == true else {
                    fputs(L("Cannot load AppIcon.icns\n", "无法加载 AppIcon.icns\n"), stderr)
                    exit(1)
                }
                for provider in Provider.allCases where NSImage.providerIcon(provider)?.isValid != true {
                    fputs(L("Cannot load the icon for \(provider.name)\n", "无法加载 \(provider.name) 的图标\n"), stderr)
                    exit(1)
                }
            }
            render(sample ? demo : query(quiet: true), sample ? demoTokens : countTokens(), to: arguments[index + 1])
        } else if arguments.contains("--tokens") {
            let start = Date(), stats = countTokens()
            print(String(format: "%.1fs", -start.timeIntervalSinceNow))
            for provider in stats.providers {
                print("\(provider.name) tokens", [1, 7, 30].map { days in "\(days)d=" + short(stats.total(provider, days: days).total) + " (" + short(stats.total(provider, days: days).new) + " new)" }.joined(separator: " "))
            }
        } else { _ = query(quiet: false) }
    }

    static func log(_ rows: [Row]) {
        let text = rows.map { row in "\(row.account.provider.abbreviation)[\(row.account.id.prefix(6))]" + (row.reading?.windows.map { $0.used.map { "\(Int($0.rounded()))" } ?? "-" }.joined(separator: "/") ?? row.error?.text ?? "?") }
        print(String(format: "%.2f", Date().timeIntervalSince1970), text.joined(separator: " "), "top", tightest(rows).map { "\($0.provider.abbreviation)\(Int($0.used.rounded()))" } ?? "-")
    }

    /// 从头统计，不读也不写已保存的结果
    private static func countTokens() -> TokenStats {
        var stats = TokenStats()
        _ = stats.scan()
        _ = stats.updateOfficial(fetch: CursorSource.usage)
        stats.days = stats.merged
        return stats
    }

    private static var demoTokens: TokenStats {
        var stats = TokenStats()
        let millions: [(Provider, [Double])] = [(.claude, [18, 24, 14, 9, 3, 11, 16, 12, 8, 5, 2, 7, 13, 10]), (.codex, [7, 15, 12, 6, 0, 4, 9, 8, 3]), (.cursor, [2, 1, 3, 0, 0, 2]), (.kimi, [3, 5, 2, 4, 1]), (.workBuddy, [1.4, 0.8, 2.1, 0, 0.6, 1.2])]
        for (provider, values) in millions {
            for (back, value) in values.enumerated() { stats.days[TokenStats.day(back: back), default: [:]][provider.rawValue] = Tokens(new: Int(value * 5e4), cached: Int(value * 95e4)) }
        }
        return stats
    }

    private static func query(quiet: Bool) -> [Row] {
        let settings = Settings.load()
        return Provider.allCases.flatMap { provider -> [Row] in
            let source = sources[provider]!, accounts = source.discover(settings)
            if accounts.isEmpty, !quiet { print("\(provider.name): not signed in") }
            return accounts.map { account in
                let start = Date()
                var reading = source.local(account, settings, changed: nil), error: Failure?, origin = "local"
                if reading.map({ -$0.at.timeIntervalSinceNow > source.maxAge }) ?? true {
                    switch source.remote(account) {
                    case .ok(let new): reading = new; origin = "remote"
                    case .failed(let message, _): error = message
                    }
                }
                if !quiet {
                    let windows = (reading?.windows ?? []).map { "\($0.label)=\($0.used.map { String(format: "%.1f%%", $0) } ?? $0.unlimitedText)" }.joined(separator: " ")
                    print("\(provider.name) [\(account.label.prefix(2))***\(account.isCurrent ? ", current" : "")] \(reading?.plan ?? "-") \(windows) \(reading.map { ago($0.at) } ?? "no data") \(origin) \(String(format: "%.2fs", -start.timeIntervalSinceNow)) \(error?.text ?? "")")
                }
                return Row(account: account, name: settings.names[account.key] ?? account.label, inMenuBar: account.isCurrent, reading: reading, error: error,
                           isStale: reading.map { -$0.at.timeIntervalSinceNow > source.maxAge + 600 } ?? false)
            }
        }
    }

    private static var demo: [Row] {
        func row(_ provider: Provider, _ name: String, _ plan: String?, _ windows: [(Window.Kind, Double?, Double)], current: Bool = true, minutes: Double = 1, error: Failure? = nil) -> Row {
            let list = windows.map { Window(kind: $0.0, used: $0.1, resetsAt: Date(timeIntervalSinceNow: $0.2 * 3600), credits: $0.1 == nil ? 50 : nil) }
            return Row(account: Account(provider: provider, id: name, label: name, home: nil, isCurrent: current), name: name, inMenuBar: current,
                       reading: list.isEmpty ? nil : Reading(windows: list, at: Date(timeIntervalSinceNow: -minutes * 60), plan: plan), error: error)
        }
        var antigravity = row(.antigravity, L("Default account", "默认账户"), nil, [(.fiveHour, 20, 3), (.weekly, 96, 50), (.fiveHour, 0, 5), (.weekly, 0, 168)])
        for index in 0..<4 { antigravity.reading?.windows[index].group = index < 2 ? "Gemini" : "Claude/GPT" }
        return [
            row(.claude, "work@example.com", "Team", [(.fiveHour, 48, 2.4), (.weekly, 65, 73)], minutes: 0),
            row(.claude, "me@example.com", "Pro", [(.fiveHour, 0, 5), (.weekly, 33, 120)], current: false, minutes: 130),
            row(.codex, "me@example.com", "Pro", [(.fiveHour, 35, 0.7), (.weekly, 85, 60)]),
            row(.cursor, "me@example.com", "Pro", [(.weekly, 70, 90), (.monthly, 0, 400)]),
            antigravity,
            row(.kimi, L("Default account", "默认账户"), nil, [(.fiveHour, 42, 1.6), (.weekly, 58, 100)], minutes: 6),
            row(.workBuddy, "WorkBuddy", nil, [], error: .tokensOnly),
        ]
    }

    private static func render(_ rows: [Row], _ stats: TokenStats, to folder: String) {
        for (name, appearance, color) in [("light", NSAppearance.Name.aqua, NSColor(white: 0.965, alpha: 1)), ("dark", .darkAqua, NSColor(white: 0.155, alpha: 1))] {
            let write = { (bitmap: NSBitmapImageRep?, file: String) in
                try? bitmap?.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder + "/\(file)-\(name).png"))
            }
            for (update, file) in [(nil, "menubar"), ("9.9.9", "menubar-update")] {
                // 菜单栏图像，放大 4 倍；模板图在这里按菜单栏的深浅着色
                let status = StatusImage(rows, update: update).image(), size = status.size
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
                    write(bitmap, file)
                }
            }
            for open in [false, true] {
                let view = QuotaView()
                view.rows = rows
                view.tokensToday = stats.today
                view.expanded = open ? Set(Provider.allCases) : []
                view.frame = NSRect(x: 0, y: 0, width: QuotaView.width, height: view.contentHeight)
                view.appearance = NSAppearance(named: appearance)
                view.background = color
                write(view.render(scale: 2), open ? "panel-expanded" : "panel")
            }
            let view = TokenView()
            view.stats = stats
            view.frame = NSRect(x: 0, y: 0, width: TokenView.width, height: view.contentHeight)
            view.appearance = NSAppearance(named: appearance)
            view.background = color
            write(view.render(scale: 2), "tokens")
            // Preview the previous day using the same hit testing as the live chart.
            view.hover(at: NSPoint(x: 311, y: 120))
            write(view.render(scale: 2), "tokens-hover")
        }
    }
}
