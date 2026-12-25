import AppKit
import ServiceManagement

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let scheduler = Scheduler()
    private var item: NSStatusItem!
    private var panel: NSPanel?
    private var view: QuotaView?
    private var monitor: Any?
    private var clock: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        item.button?.imagePosition = .imageLeading
        updateTitle()
        let logging = CommandLine.arguments.contains("--log")   // 调试：每次变化打印一行
        scheduler.onChange = { [unowned self] in
            updateTitle()
            layout()
            if logging { Debug.log(scheduler.rows) }
        }
        scheduler.start()
        if CommandLine.arguments.contains("--open-panel") { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.openPanel() } }
    }

    func applicationWillTerminate(_ notification: Notification) { scheduler.flush() }

    // MARK: 菜单栏

    private func updateTitle() {
        guard let button = item.button else { return }
        let top = tightest(scheduler.rows), used = top?.used ?? 0
        let title = top.map { " \($0.provider.abbreviation) \(Int($0.used.rounded()))%" } ?? " —"
        if button.title != title {
            var attributes: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)]
            if used >= 80 { attributes[.foregroundColor] = tint(used) }
            button.attributedTitle = NSAttributedString(string: title, attributes: attributes)
            button.image = ring(used)
        }
        button.toolTip = top.map { "\($0.provider.name) \($0.window.label) 已用 \(Int($0.used.rounded()))%" }
    }

    private func ring(_ used: Double) -> NSImage {
        let image = NSImage(size: NSSize(width: 15, height: 15), flipped: false) { _ in
            func arc(_ fraction: Double, _ color: NSColor) {
                let path = NSBezierPath()
                path.lineWidth = 2.4
                path.lineCapStyle = .round
                path.appendArc(withCenter: NSPoint(x: 7.5, y: 7.5), radius: 5.6, startAngle: 90, endAngle: 90 - 360 * fraction, clockwise: true)
                color.setStroke()
                path.stroke()
            }
            arc(0.9999, (used >= 80 ? tint(used) : .black).withAlphaComponent(0.25))
            if used > 0 { arc(min(used, 99.99) / 100, used >= 80 ? tint(used) : .black) }
            return true
        }
        image.isTemplate = used < 80
        return image
    }

    @objc private func clicked() {
        if NSApp.currentEvent?.type == .rightMouseDown, let button = item.button {
            closePanel()
            makeMenu().popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY + 5), in: button)
        } else if panel != nil { closePanel() } else { openPanel() }
    }

    // MARK: 面板

    private func openPanel() {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .popUpMenu
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let glass = NSVisualEffectView()
        glass.material = .popover
        glass.state = .active
        glass.blendingMode = .behindWindow
        glass.wantsLayer = true
        glass.layer?.cornerRadius = 14
        glass.layer?.cornerCurve = .continuous
        glass.layer?.masksToBounds = true
        panel.contentView = glass

        let view = QuotaView()
        view.autoresizingMask = [.width, .height]
        view.onMenu = { [unowned self] view, point in makeMenu().popUp(positioning: nil, at: point, in: view) }
        glass.addSubview(view)
        self.panel = panel
        self.view = view
        layout()
        view.frame = NSRect(origin: .zero, size: panel.frame.size)
        panel.orderFrontRegardless()

        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in self?.closePanel() }
        let clock = Timer(timeInterval: 30, repeats: true) { [weak self] _ in self?.view?.needsDisplay = true }   // 更新倒计时
        RunLoop.main.add(clock, forMode: .common)
        self.clock = clock
        scheduler.refresh(.open)
    }

    private func closePanel() {
        guard let panel else { return }
        panel.orderOut(nil)
        self.panel = nil
        view = nil
        clock?.invalidate()
        clock = nil
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { malloc_zone_pressure_relief(nil, 0) }
    }

    private func layout() {
        guard let panel, let view, let button = item.button, let window = button.window, let screen = (window.screen ?? NSScreen.main)?.visibleFrame else { return }
        view.rows = scheduler.rows
        view.isLoaded = scheduler.isLoaded
        let anchor = window.convertToScreen(button.convert(button.bounds, to: nil)), height = view.contentHeight
        let x = min(max(anchor.midX - QuotaView.width / 2, screen.minX + 8), screen.maxX - QuotaView.width - 8)
        let frame = NSRect(x: x, y: anchor.minY - 6 - height, width: QuotaView.width, height: height)
        if panel.frame != frame { panel.setFrame(frame, display: false) }
        view.needsDisplay = true
    }

    // MARK: 菜单

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        add(menu, "立即刷新") { [unowned self] in scheduler.refresh(.manual) }
        menu.addItem(.separator())

        let accounts = NSMenu()
        for account in scheduler.allAccounts {
            let name = scheduler.name(account), entry = NSMenuItem(title: account.provider.name + (name.isEmpty ? "" : " · " + name), action: nil, keyEquivalent: "")
            entry.submenu = accountMenu(account)
            accounts.addItem(entry)
        }
        let list = NSMenuItem(title: "账户", action: nil, keyEquivalent: "")
        list.submenu = accounts
        list.isEnabled = accounts.numberOfItems > 0
        menu.addItem(list)

        let adding = NSMenu()
        for provider in Provider.allCases { add(adding, provider.name + "…") { [unowned self] in addAccount(provider) } }
        let addItem = NSMenuItem(title: "添加账户", action: nil, keyEquivalent: "")
        addItem.submenu = adding
        menu.addItem(addItem)

        menu.addItem(.separator())
        let connected = ClaudePlugin.isInstalled
        add(menu, connected ? "断开 Claude Code 实时数据…" : "连接 Claude Code 实时数据…") { [unowned self] in toggleClaudePlugin(connected) }
        if Bundle.main.bundleIdentifier != nil {
            let enabled = SMAppService.mainApp.status == .enabled
            add(menu, "登录时启动", checked: enabled) { [unowned self] in
                do { try enabled ? SMAppService.mainApp.unregister() : SMAppService.mainApp.register() } catch { alert("无法更改登录项", error.localizedDescription) }
            }
        }
        menu.addItem(.separator())
        add(menu, "退出 QuotaBar") { NSApp.terminate(nil) }
        return menu
    }

    private func accountMenu(_ account: Account) -> NSMenu {
        let menu = NSMenu(), key = account.key, shown = scheduler.isInMenuBar(account), hidden = scheduler.settings.hidden.contains(key)
        add(menu, "参与菜单栏显示", checked: shown) { [unowned self] in scheduler.settings.menuBar[key] = !shown }
        add(menu, "在面板中显示", checked: !hidden) { [unowned self] in
            if hidden { scheduler.settings.hidden.remove(key); scheduler.refresh(.timer) } else { scheduler.settings.hidden.insert(key) }
        }
        add(menu, "改名…") { [unowned self] in
            let field = NSTextField(string: scheduler.name(account))
            field.frame = NSRect(x: 0, y: 0, width: 240, height: 24)
            guard alert("账户名称", "留空则恢复默认名称。", field: field, buttons: ["好", "取消"]) else { return }
            let name = field.stringValue.trimmingCharacters(in: .whitespaces)
            scheduler.settings.names[key] = name.isEmpty ? nil : name
        }
        let saved = account.provider == .cursor && !account.isCurrent
        if account.home != nil || saved {
            menu.addItem(.separator())
            add(menu, "移除…") { [unowned self] in
                guard alert("移除这个账户？", "只会删除 QuotaBar 保存的这份登录，不影响其他位置的登录。", buttons: ["移除", "取消"]) else { return }
                AccountSetup.remove(account)
                if saved { scheduler.settings.cursor.removeAll { $0.id == account.id } }
                scheduler.rewatch()
                scheduler.refresh(.timer)
            }
        }
        return menu
    }

    private func add(_ menu: NSMenu, _ title: String, checked: Bool = false, _ action: @escaping () -> Void) {
        let entry = NSMenuItem(title: title, action: #selector(runAction(_:)), keyEquivalent: "")
        entry.target = self
        entry.representedObject = action
        entry.state = checked ? .on : .off
        menu.addItem(entry)
    }
    @objc private func runAction(_ sender: NSMenuItem) { (sender.representedObject as? () -> Void)?() }

    @discardableResult
    private func alert(_ title: String, _ message: String, field: NSTextField? = nil, buttons: [String] = ["好"]) -> Bool {
        closePanel()
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        buttons.forEach { alert.addButton(withTitle: $0) }
        alert.accessoryView = field
        alert.window.initialFirstResponder = field
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal() == .alertFirstButtonReturn
    }

    // MARK: 添加账户与 Claude 插件

    private func addAccount(_ provider: Provider) {
        guard alert("添加 \(provider.name) 账户", AccountSetup.explanation(provider), buttons: ["打开终端登录", "取消"]) else { return }
        if provider == .cursor {
            guard let saved = CursorSource.saveCurrent() else {
                // 还没有登录过，直接登录即可
                if CursorSource.currentToken() == nil { AccountSetup.login(provider) } else { alert("无法保存当前的 Cursor 登录", "未做任何更改。") }
                return
            }
            scheduler.settings.cursor.removeAll { $0.id == saved.id }
            scheduler.settings.cursor.append(saved)
        }
        if let problem = AccountSetup.login(provider) { alert("无法开始登录", problem); return }
        // 登录在终端里完成，之后几分钟内多检查几次
        for delay in [15.0, 30, 60, 120, 240] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in self?.scheduler.rewatch(); self?.scheduler.refresh(.timer) }
        }
    }

    private func toggleClaudePlugin(_ connected: Bool) {
        let message = connected
            ? "将从 Claude Code 卸载 quotabar 插件。之后 Claude 额度只能不定时更新。"
            : "将在 Claude Code 中安装 quotabar 插件。它只把 5 小时和每周的已用百分比、重置时间写到本机，不读取对话，也不改状态栏设置。新开的会话生效。"
        guard alert(connected ? "断开 Claude Code？" : "连接 Claude Code？", message, buttons: [connected ? "断开" : "连接", "取消"]) else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            let problem = connected ? ClaudePlugin.uninstall() : ClaudePlugin.install()
            DispatchQueue.main.async { if let problem { self.alert("操作没有完成", problem) } }
        }
    }
}
