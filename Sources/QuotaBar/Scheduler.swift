import AppKit
import CoreServices

enum Trigger { case event, timer, open, manual }

/// 决定某个账户现在要不要联网查询。返回 nil 表示不查，否则为距离可以查询的秒数（0 = 现在）。
func delayUntilQuery(age: TimeInterval, hasExpiredWindow: Bool, isCurrent: Bool, eventGap: TimeInterval?, maxAge: TimeInterval, trigger: Trigger) -> TimeInterval? {
    let gap = eventGap ?? 300
    switch trigger {
    case .manual: return age >= 10 ? 0 : nil
    case .event:
        guard let eventGap, isCurrent else { return nil }
        return max(0, eventGap - age)          // 间隔没到就推迟，不丢最后一次变化
    case .open, .timer:
        let limit = !isCurrent ? 6 * 3600 : trigger == .open || hasExpiredWindow ? gap : maxAge
        return age >= limit ? 0 : nil
    }
}

/// 所有状态都在主线程；读文件走 `quick`，联网和子进程走 `slow`，两者各自串行。
final class Scheduler {
    private(set) var rows: [Row] = []
    private(set) var isLoaded = false
    var settings = Settings.load() { didSet { settings.save(); rebuild() } }
    var onChange: () -> Void = {}
    /// 开始或结束一次查询
    var onActivity: () -> Void = {}

    private let quick = DispatchQueue(label: "quota.local", qos: .utility)
    private let slow = DispatchQueue(label: "quota.remote", qos: .utility)
    private var accounts: [Provider: [Account]] = [:]
    private var readings = Cache.load()
    private var errors: [String: Failure] = [:]
    private var failures: [String: Int] = [:]
    private var blocked: [String: (until: Date, byServer: Bool)] = [:]
    private var inFlight = Set<String>()
    var isRefreshing: Bool { !inFlight.isEmpty }
    private var lastScan: [Provider: Date] = [:]
    private var pendingScan: [Provider: DispatchWorkItem] = [:]
    private var changedFiles: [Provider: Set<String>] = [:]
    private var quietUntil: [Provider: Date] = [:]
    private var stream: FSEventStreamRef?
    private var watched: [(Provider, String)] = []
    private var cacheSave: DispatchWorkItem?

    func start() {
        rewatch()
        let timer = Timer(timeInterval: 300, repeats: true) { [weak self] _ in self?.refresh(.timer) }
        timer.tolerance = 60
        RunLoop.main.add(timer, forMode: .common)
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { self?.refresh(.timer) }   // 等网络恢复
        }
        refresh(.timer)
    }

    func refresh(_ trigger: Trigger) { Provider.allCases.forEach { scan($0, trigger) } }

    /// 立即把待写的缓存落盘
    func flush() { if cacheSave != nil { cacheSave?.cancel(); cacheSave = nil; Cache.save(readings) } }

    // MARK: 扫描

    private func scan(_ provider: Provider, _ trigger: Trigger) {
        if trigger == .event, let last = lastScan[provider], -last.timeIntervalSinceNow < 2 {
            scanLater(provider, after: 2 + last.timeIntervalSinceNow)
            return
        }
        lastScan[provider] = Date()
        let source = sources[provider]!, settings = settings
        let changed = changedFiles.removeValue(forKey: provider)
        quick.async {
            let found = autoreleasepool { source.discover(settings) }
            let local = found.map { account in autoreleasepool { source.local(account, settings, changed: trigger == .event ? changed ?? [] : nil) } }
            DispatchQueue.main.async { self.merge(provider, found, local, trigger) }
        }
    }

    private func scanLater(_ provider: Provider, after delay: TimeInterval) {
        guard pendingScan[provider] == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            self?.pendingScan[provider] = nil
            self?.scan(provider, .event)
        }
        pendingScan[provider] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0.05, delay), execute: work)
    }

    private func merge(_ provider: Provider, _ found: [Account], _ local: [Reading?], _ trigger: Trigger) {
        let source = sources[provider]!
        accounts[provider] = found
        noteLogins(provider, found)
        for (account, reading) in zip(found, local) {
            if let reading, reading.at > (readings[account.key]?.at ?? .distantPast) { store(reading, account) }
        }
        rebuild()

        for account in found where !settings.hidden.contains(account.key) && !inFlight.contains(account.key) {
            if let block = blocked[account.key], block.until > Date(), block.byServer || trigger != .manual { continue }
            let reading = readings[account.key]
            guard let delay = delayUntilQuery(age: reading.map { -$0.at.timeIntervalSinceNow } ?? .infinity,
                                              hasExpiredWindow: reading?.windows.contains { $0.isExpired() } ?? false,
                                              isCurrent: account.isCurrent, eventGap: source.eventGap, maxAge: source.maxAge, trigger: trigger) else { continue }
            if delay > 0 { scanLater(provider, after: delay) } else { query(account, source) }
        }
    }

    /// 记录 Codex 目录里换过账户的时间，之前的日志不算在新账户上
    private func noteLogins(_ provider: Provider, _ found: [Account]) {
        guard provider == .codex else { return }
        for account in found {
            let folder = account.home ?? Paths.home + "/.codex"
            guard settings.seen[folder]?.id != account.id else { continue }
            settings.seen[folder] = .init(id: account.id, since: settings.seen[folder] == nil ? .distantPast : Date())
        }
    }

    private func query(_ account: Account, _ source: Source) {
        inFlight.insert(account.key)
        onActivity()
        slow.async {
            let result = autoreleasepool { source.remote(account) }
            DispatchQueue.main.async {
                self.inFlight.remove(account.key)
                if source.writesWhenQueried { self.quietUntil[account.provider] = Date(timeIntervalSinceNow: 3) }
                self.finish(account, result)
                self.onActivity()
                malloc_zone_pressure_relief(nil, 0)
            }
        }
    }

    private func finish(_ account: Account, _ result: FetchResult) {
        let key = account.key
        switch result {
        case .ok(let reading):
            failures[key] = nil
            blocked[key] = nil
            store(reading, account)
        case .failed(let message, let retryAfter):
            errors[key] = message
            let count = (failures[key] ?? 0) + 1
            failures[key] = count
            blocked[key] = (Date(timeIntervalSinceNow: retryAfter ?? min(3600, 60 * pow(2, Double(min(count, 6))))), retryAfter != nil)
        }
        rebuild()
    }

    private func store(_ reading: Reading, _ account: Account) {
        errors[account.key] = nil
        readings[account.key] = reading
        guard cacheSave == nil else { return }
        let work = DispatchWorkItem { [weak self] in self?.cacheSave = nil; if let self { Cache.save(self.readings) } }
        cacheSave = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 30, execute: work)
    }

    // MARK: 界面数据

    /// 含隐藏的账户，供菜单使用
    var allAccounts: [Account] { Provider.allCases.flatMap { accounts[$0] ?? [] } }

    func name(_ account: Account) -> String { settings.names[account.key] ?? account.label }
    func isInMenuBar(_ account: Account) -> Bool { settings.menuBar[account.key] ?? account.isCurrent }

    private func rebuild() {
        let new = allAccounts.filter { !settings.hidden.contains($0.key) }.map { account in
            let reading = readings[account.key]
            let limit = account.isCurrent ? max(1200, sources[account.provider]!.maxAge + 600) : 12 * 3600
            return Row(account: account, name: name(account), inMenuBar: isInMenuBar(account), reading: reading,
                       error: errors[account.key], isStale: reading.map { -$0.at.timeIntervalSinceNow > limit } ?? false)
        }
        let loaded = Provider.allCases.allSatisfy { accounts[$0] != nil }
        guard new != rows || loaded != isLoaded else { return }
        rows = new
        isLoaded = loaded
        onChange()
    }

    // MARK: 监听目录

    func rewatch() {
        if let stream { FSEventStreamStop(stream); FSEventStreamInvalidate(stream); FSEventStreamRelease(stream) }
        stream = nil
        try? FileManager.default.createDirectory(atPath: Paths.claudeLive, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        watched = Provider.allCases.flatMap { provider in sources[provider]!.watched.map { (provider, resolved($0)) } }
        let callback: FSEventStreamCallback = { _, info, _, paths, _, _ in
            let scheduler = Unmanaged<Scheduler>.fromOpaque(info!).takeUnretainedValue()
            scheduler.changed(unsafeBitCast(paths, to: NSArray.self) as? [String] ?? [])
        }
        var context = FSEventStreamContext(version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        guard let created = FSEventStreamCreate(nil, callback, &context, watched.map(\.1) as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 1,
                                                FSEventStreamCreateFlags(kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagIgnoreSelf | kFSEventStreamCreateFlagFileEvents)) else { return }
        FSEventStreamSetDispatchQueue(created, .main)
        FSEventStreamStart(created)
        stream = created
    }

    private func changed(_ paths: [String]) {
        for provider in Provider.allCases {
            let folders = watched.filter { $0.0 == provider }.map(\.1)
            let matching = paths.filter { path in folders.contains { path == $0 || path.hasPrefix($0 + "/") } }
            if matching.isEmpty { continue }
            if sources[provider]!.writesWhenQueried {
                let querying = inFlight.contains { $0.hasPrefix(provider.rawValue + ":") }
                if querying || (quietUntil[provider] ?? .distantPast) > Date() { continue }
            }
            changedFiles[provider, default: []].formUnion(matching)
            scan(provider, .event)
        }
    }
}
