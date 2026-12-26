import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let scheduler = Scheduler()
    private var updateTimer: Timer?
    private var update: UpdateChecker.Release?
    private var isUpdating = false
    private let tokens = TokenCounter()
    private var item: NSStatusItem!
    private var panel: NSPanel?
    private var view: PanelView?
    private var glass: NSView?
    private var monitor: Any?
    private var clock: Timer?
    private var shown: StatusImage?

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        item.button?.imagePosition = .imageOnly
        updateTitle()
        let logging = CommandLine.arguments.contains("--log")
        scheduler.onChange = { [unowned self] in
            updateTitle()
            layout()
            if logging { Debug.log(scheduler.rows) }
        }
        scheduler.onActivity = { [unowned self] in layout() }
        scheduler.start()
        tokens.onChange = { [unowned self] in
            layout()
            if logging { print("tokens", tokens.isScanning ? "scanning" : "done", TokenStats.day(Date()), tokens.stats.total(days: 1).total) }
        }
        if scheduler.settings.countsTokens ?? true { tokens.start() }
        installEditMenu()
        enableLoginItemOnce()
        checkForUpdate()
        let opensTokens = CommandLine.arguments.contains("--open-tokens")
        if opensTokens || CommandLine.arguments.contains("--open-panel") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.openPanel(); if opensTokens { self.showTokens() } }
        }
    }

    func applicationWillTerminate(_ notification: Notification) { scheduler.flush() }

    /// Menu bar apps need an Edit menu for standard text shortcuts.
    private func installEditMenu() {
        let edit = NSMenu(title: "Edit"), item = NSMenuItem(), main = NSMenu()
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        item.submenu = edit
        main.addItem(item)
        NSApp.mainMenu = main
    }

    /// Register the login item only on first launch from Applications.
    private func enableLoginItemOnce() {
        guard scheduler.settings.loginItemSet == nil, Bundle.main.bundlePath.hasPrefix("/Applications/") else { return }
        do {
            if SMAppService.mainApp.status != .enabled { try SMAppService.mainApp.register() }
            scheduler.settings.loginItemSet = true
        } catch { NSLog("QuotaKite: could not register login item: %@", error.localizedDescription) }   // Retry on the next launch.
    }

    // MARK: Menu bar

    private func updateTitle() {
        guard let button = item.button else { return }
        let status = StatusImage(scheduler.rows, update: update?.version)
        guard status != shown else { return }
        shown = status
        button.image = status.image()
        button.toolTip = status.description
        button.setAccessibilityLabel(status.description)
    }

    @objc private func clicked() {
        if NSApp.currentEvent?.type == .rightMouseDown, let button = item.button {
            closePanel()
            makeMenu().popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY + 5), in: button)
        } else if panel != nil { closePanel() } else { openPanel() }
    }

    private func checkForUpdate() {
        updateTimer?.invalidate()
        guard scheduler.settings.checksForUpdates ?? true,
              let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
            update = nil
            updateTitle()
            return
        }
        update = UpdateChecker.available(in: scheduler.settings, current: current)
        updateTitle()
        let now = Date(), delay = UpdateChecker.delay(since: scheduler.settings.lastUpdateCheck, now: now)
        let next = now.addingTimeInterval(delay > 0 ? delay : UpdateChecker.interval)
        let timer = Timer(fire: next, interval: 0, repeats: false) { [weak self] _ in self?.checkForUpdate() }
        timer.tolerance = 600
        RunLoop.main.add(timer, forMode: .common)
        updateTimer = timer
        guard delay == 0 else { return }
        // Count attempts, including failed requests, so relaunching cannot trigger a retry.
        scheduler.settings.lastUpdateCheck = now
        DispatchQueue.global(qos: .utility).async {
            guard let release = UpdateChecker.check() else { return }
            DispatchQueue.main.async {
                self.scheduler.settings.latestRelease = release
                self.update = UpdateChecker.available(in: self.scheduler.settings, current: current)
                self.updateTitle()
                if CommandLine.arguments.contains("--log") { print("update", self.update?.version ?? "-") }
            }
        }
    }

    private func installUpdate(_ release: UpdateChecker.Release) {
        guard !isUpdating, update == release else { return }
        guard alert(L("Update to QuotaKite \(release.version)?", "更新到 QuotaKite \(release.version)？"),
                    L("QuotaKite will download the update from GitHub and restart.", "QuotaKite 将从 GitHub 下载更新并重新启动。"),
                    buttons: [L("Update and Restart", "更新并重启"), L("Cancel", "取消")]) else { return }
        isUpdating = true
        Task { @MainActor in
            do {
                try await UpdateInstaller.install(release)
                NSApp.terminate(nil)
            } catch {
                isUpdating = false
                let message = (error as? UpdateInstaller.Failure) == .invalidPackage
                    ? L("The update failed verification. Nothing was installed.", "更新包校验失败，未安装更新。")
                    : L("Try again or download the update from GitHub.", "请重试，或前往 GitHub 手动下载更新。")
                if alert(L("Couldn't Update QuotaKite", "无法更新 QuotaKite"), message,
                         buttons: [L("Open Release Page", "打开发布页"), L("Cancel", "取消")]) {
                    NSWorkspace.shared.open(release.page)
                }
            }
        }
    }

    // MARK: Panel

    private func openPanel(showingTokens: Bool = false) {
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

        self.panel = panel
        self.glass = glass
        showingTokens ? showTokens() : showQuotas()
        panel.orderFrontRegardless()

        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in self?.closePanel() }
        let clock = Timer(timeInterval: 30, repeats: true) { [weak self] _ in   // 更新倒计时和用量
            self?.view?.needsDisplay = true
            if self?.view is TokenView { self?.tokens.refresh() }
        }
        RunLoop.main.add(clock, forMode: .common)
        self.clock = clock
        scheduler.refresh(.open)
    }

    private func showQuotas() {
        let view = QuotaView()
        view.onRefresh = { [unowned self] in scheduler.refresh(.manual) }
        view.onResize = { [unowned self] in layout() }
        view.onTokens = { [unowned self] in showTokens() }
        view.onAdd = { [unowned self] view, point in makeAddMenu().popUp(positioning: nil, at: point, in: view) }
        show(view)
    }

    private func showTokens() {
        let view = TokenView()
        view.onBack = { [unowned self] in showQuotas() }
        show(view)
        tokens.refresh()
    }

    private func show(_ view: PanelView) {
        guard let panel, let glass else { return }
        panel.acceptsMouseMovedEvents = view is TokenView
        view.autoresizingMask = [.width, .height]
        view.onMenu = { [unowned self] view, point in makeMenu().popUp(positioning: nil, at: point, in: view) }
        self.view?.removeFromSuperview()
        self.view = view
        glass.addSubview(view)
        layout()
        view.frame = NSRect(origin: .zero, size: panel.frame.size)
    }

    private func closePanel() {
        guard let panel else { return }
        panel.orderOut(nil)
        self.panel = nil
        view = nil
        glass = nil
        clock?.invalidate()
        clock = nil
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { malloc_zone_pressure_relief(nil, 0) }
    }

    private func layout() {
        guard let panel, let view, let button = item.button, let window = button.window, let screen = (window.screen ?? NSScreen.main)?.visibleFrame else { return }
        if let view = view as? QuotaView {
            view.rows = scheduler.rows
            view.isLoaded = scheduler.isLoaded
            view.isRefreshing = scheduler.isRefreshing
            view.showsTokens = tokens.isEnabled
            view.tokensToday = tokens.stats.today
        } else if let view = view as? TokenView {
            view.stats = tokens.stats
            view.isScanning = tokens.isScanning
        }
        let anchor = window.convertToScreen(button.convert(button.bounds, to: nil)), height = view.contentHeight
        let x = min(max(anchor.midX - QuotaView.width / 2, screen.minX + 8), screen.maxX - QuotaView.width - 8)
        let frame = NSRect(x: x, y: anchor.minY - 6 - height, width: QuotaView.width, height: height)
        if panel.frame != frame { panel.setFrame(frame, display: false) }
        view.needsDisplay = true
    }

    // MARK: Menu

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        if isUpdating {
            menu.addItem(NSMenuItem(title: L("Updating QuotaKite…", "正在更新 QuotaKite…"), action: nil, keyEquivalent: ""))
            menu.addItem(.separator())
        } else if let update {
            if update.digest != nil {
                add(menu, L("Update to QuotaKite \(update.version)…", "更新到 QuotaKite \(update.version)…")) { [unowned self] in installUpdate(update) }
            } else {
                add(menu, L("View QuotaKite \(update.version) on GitHub…", "在 GitHub 上查看 QuotaKite \(update.version)…")) { NSWorkspace.shared.open(update.page) }
            }
            menu.addItem(.separator())
        }
        add(menu, L("Refresh Now", "立即刷新")) { [unowned self] in scheduler.refresh(.manual) }
        if tokens.isEnabled {
            add(menu, L("Token Usage", "Token 用量")) { [unowned self] in panel == nil ? openPanel(showingTokens: true) : showTokens() }
        }
        menu.addItem(.separator())

        let accounts = NSMenu()
        for account in scheduler.allAccounts {
            let name = scheduler.name(account), entry = NSMenuItem(title: account.provider.name + (name.isEmpty ? "" : " · " + name), action: nil, keyEquivalent: "")
            entry.submenu = accountMenu(account)
            accounts.addItem(entry)
        }
        let list = NSMenuItem(title: L("Accounts", "账户"), action: nil, keyEquivalent: "")
        list.submenu = accounts
        list.isEnabled = accounts.numberOfItems > 0
        menu.addItem(list)

        let addItem = NSMenuItem(title: L("Add Tool or Account", "添加工具或账户"), action: nil, keyEquivalent: "")
        addItem.submenu = makeAddMenu()
        menu.addItem(addItem)

        menu.addItem(.separator())
        let connected = ClaudePlugin.isInstalled
        add(menu, connected ? L("Disconnect Claude Code Live Data…", "断开 Claude Code 实时数据…") : L("Connect Claude Code Live Data…", "连接 Claude Code 实时数据…")) { [unowned self] in toggleClaudePlugin(connected) }
        if Bundle.main.bundleIdentifier != nil {
            let enabled = SMAppService.mainApp.status == .enabled
            add(menu, L("Launch at Login", "登录时启动"), checked: enabled) { [unowned self] in
                do { try enabled ? SMAppService.mainApp.unregister() : SMAppService.mainApp.register() } catch { alert(L("Couldn't Change Login Item", "无法更改登录项"), error.localizedDescription) }
            }
        }
        let counting = tokens.isEnabled
        add(menu, L("Count Token Usage", "统计 Token 用量"), checked: counting) { [unowned self] in
            scheduler.settings.countsTokens = !counting
            counting ? tokens.stop() : tokens.start()
            if counting, view is TokenView { showQuotas() } else { layout() }
        }
        let checking = scheduler.settings.checksForUpdates ?? true
        add(menu, L("Check for Updates Automatically", "自动检查更新"), checked: checking) { [unowned self] in
            scheduler.settings.checksForUpdates = !checking
            checkForUpdate()
        }
        let languages = NSMenu()
        for language in Language.allCases { add(languages, language.name, checked: language == .current) { [unowned self] in setLanguage(language) } }
        let languageItem = NSMenuItem(title: "Language / 语言", action: nil, keyEquivalent: "")
        languageItem.submenu = languages
        menu.addItem(languageItem)
        menu.addItem(.separator())
        add(menu, L("Quit QuotaKite", "退出 QuotaKite")) { NSApp.terminate(nil) }
        return menu
    }

    /// 检测到的工具可以再加账户；没检测到的列在下面，由用户手动添加
    private func makeAddMenu() -> NSMenu {
        let menu = NSMenu(), detected = Set(scheduler.allAccounts.map(\.provider))
        func entries(_ provider: Provider) {
            if provider.keyHosts.isEmpty { add(menu, provider.name + "…") { [unowned self] in addAccount(provider) } }
            for (name, host) in provider.keyHosts { add(menu, name + "…") { [unowned self] in addKey(provider, name, host) } }
        }
        Provider.allCases.filter { detected.contains($0) && ($0.canAddAccounts || !$0.keyHosts.isEmpty) }.forEach(entries)
        let missing = Provider.allCases.filter { !detected.contains($0) }
        if !missing.isEmpty {
            if menu.numberOfItems > 0 { menu.addItem(.separator()) }
            menu.addItem(NSMenuItem(title: L("Not Detected on This Mac", "本机未检测到"), action: nil, keyEquivalent: ""))
            missing.forEach(entries)
        }
        return menu
    }

    private func setLanguage(_ language: Language) {
        Language.current = language
        scheduler.settings.language = language
        shown = nil
        updateTitle()
        layout()
        scheduler.refresh(.timer)   // 账户的默认名称在扫描时生成
    }

    private func accountMenu(_ account: Account) -> NSMenu {
        let menu = NSMenu(), key = account.key, shown = scheduler.isInMenuBar(account), hidden = scheduler.settings.hidden.contains(key)
        add(menu, L("Show in Menu Bar", "参与菜单栏显示"), checked: shown) { [unowned self] in scheduler.settings.menuBar[key] = !shown }
        add(menu, L("Show in Panel", "在面板中显示"), checked: !hidden) { [unowned self] in
            if hidden { scheduler.settings.hidden.remove(key); scheduler.refresh(.timer) } else { scheduler.settings.hidden.insert(key) }
        }
        add(menu, L("Rename…", "改名…")) { [unowned self] in
            let field = NSTextField(string: scheduler.name(account))
            field.frame = NSRect(x: 0, y: 0, width: 240, height: 24)
            guard alert(L("Account Name", "账户名称"), L("Leave empty to restore the default name.", "留空则恢复默认名称。"), field: field, buttons: [L("OK", "好"), L("Cancel", "取消")]) else { return }
            let name = field.stringValue.trimmingCharacters(in: .whitespaces)
            scheduler.settings.names[key] = name.isEmpty ? nil : name
        }
        let saved = account.provider == .cursor && !account.isCurrent
        if account.home != nil || saved || KeyStore.owns(account) {
            menu.addItem(.separator())
            add(menu, L("Remove…", "移除…")) { [unowned self] in
                guard alert(L("Remove This Account?", "移除这个账户？"), L("This only deletes the sign-in saved by QuotaKite. Sign-ins elsewhere aren't affected.", "只会删除 QuotaKite 保存的这份登录，不影响其他位置的登录。"), buttons: [L("Remove", "移除"), L("Cancel", "取消")]) else { return }
                AccountSetup.remove(account)
                if KeyStore.owns(account) {
                    KeyStore.delete(account)
                    scheduler.settings.keys?.removeAll { $0.id == account.id && $0.provider == account.provider }
                }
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
    private func alert(_ title: String, _ message: String, field: NSTextField? = nil, buttons: [String] = [L("OK", "好")]) -> Bool {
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

    /// 填写 API 密钥。先向官方接口查一次，被拒绝就不保存
    private func addKey(_ provider: Provider, _ name: String, _ host: String?) {
        let field = NSSecureTextField(string: "")
        field.frame = NSRect(x: 0, y: 0, width: 300, height: 24)
        field.placeholderString = L("API key", "API 密钥")
        guard alert(L("Add \(name)", "添加 \(name)"), L("If you sign in with the official tool, QuotaKite finds it automatically. Otherwise, paste an API key from your plan. It's stored in your keychain and sent only to the official service.", "用官方工具登录后，QuotaKite 会自动识别。也可以在这里粘贴套餐的 API 密钥：只保存在钥匙串，只发给官方服务。"),
                    field: field, buttons: [L("Add", "添加"), L("Cancel", "取消")]) else { return }
        let key = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard KeyStore.isValid(key) else { alert(L("Invalid Key", "密钥无效"), L("Check that you copied the whole key.", "请检查是否复制完整。")); return }
        let account = Account(provider: provider, id: KeyStore.id(key, host: host), label: name, home: nil, isCurrent: true)
        DispatchQueue.global(qos: .userInitiated).async {
            let saved = KeyStore.save(key, account)
            var problem = saved ? nil : L("Couldn't save the key to your keychain.", "无法把密钥保存到钥匙串。")
            if saved, case .failed(let failure, _) = sources[provider]!.remote(account), failure == .signedOut || failure == .noPlan {
                problem = failure == .signedOut ? L("The service rejected this key.", "服务拒绝了这个密钥。") : failure.text
                KeyStore.delete(account)
            }
            DispatchQueue.main.async {
                if let problem { self.alert(L("Couldn't Add \(name)", "无法添加 \(name)"), problem); return }
                self.scheduler.settings.keys = (self.scheduler.settings.keys ?? []).filter { $0.id != account.id || $0.provider != provider } + [.init(provider: provider, id: account.id, label: name)]
                self.scheduler.refresh(.timer)
            }
        }
    }

    private func addAccount(_ provider: Provider) {
        guard provider.canAddAccounts else {
            if alert(L("\(provider.name) Wasn't Detected", "没有检测到 \(provider.name)"), L("Install the official \(provider.name) app or command-line tool and sign in. QuotaKite finds it automatically within 5 minutes, or when you click ↻.", "请安装官方的 \(provider.name) 应用或命令行工具并登录。QuotaKite 会在 5 分钟内自动识别，点 ↻ 可以立即检测。"), buttons: [L("Open Website", "打开官网"), L("Cancel", "取消")]) {
                NSWorkspace.shared.open(URL(string: provider.website)!)
            }
            return
        }
        guard alert(L("Add \(provider.name) Account", "添加 \(provider.name) 账户"), AccountSetup.explanation(provider), buttons: [L("Sign In in Terminal", "打开终端登录"), L("Cancel", "取消")]) else { return }
        if provider == .cursor {
            guard let saved = CursorSource.saveCurrent() else {
                // 还没有登录过，直接登录即可
                if CursorSource.currentToken() == nil { AccountSetup.login(provider) } else { alert(L("Couldn't Save the Current Cursor Sign-in", "无法保存当前的 Cursor 登录"), L("Nothing was changed.", "未做任何更改。")) }
                return
            }
            scheduler.settings.cursor.removeAll { $0.id == saved.id }
            scheduler.settings.cursor.append(saved)
        }
        if let problem = AccountSetup.login(provider) { alert(L("Couldn't Start Sign-in", "无法开始登录"), problem); return }
        // 登录在终端里完成，之后几分钟内多检查几次
        for delay in [15.0, 30, 60, 120, 240] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in self?.scheduler.rewatch(); self?.scheduler.refresh(.timer) }
        }
    }

    private func toggleClaudePlugin(_ connected: Bool) {
        let message = connected
            ? L("This uninstalls the quotakite plugin from Claude Code. Claude quotas will then update only occasionally.", "将从 Claude Code 卸载 quotakite 插件。之后 Claude 额度只能不定时更新。")
            : L("This installs the quotakite plugin in Claude Code. It only writes your 5-hour and weekly usage percentages and reset times to this Mac. It doesn't read conversations or change your status line. Takes effect in new sessions.", "将在 Claude Code 中安装 quotakite 插件。它只把 5 小时和每周的已用百分比、重置时间写到本机，不读取对话，也不改状态栏设置。新开的会话生效。")
        guard alert(connected ? L("Disconnect Claude Code?", "断开 Claude Code？") : L("Connect Claude Code?", "连接 Claude Code？"), message, buttons: [connected ? L("Disconnect", "断开") : L("Connect", "连接"), L("Cancel", "取消")]) else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            let problem = connected ? ClaudePlugin.uninstall() : ClaudePlugin.install()
            DispatchQueue.main.async { if let problem { self.alert(L("Couldn't Finish", "操作没有完成"), problem) } }
        }
    }
}
