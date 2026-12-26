import Foundation

struct Settings: Codable {
    struct Saved: Codable { var id: String; var label: String }
    struct SavedKey: Codable { var provider: Provider; var id: String; var label: String }
    struct Seen: Codable { var id: String; var since: Date }

    var names: [String: String] = [:]
    var hidden: Set<String> = []
    /// 用户对“是否参与菜单栏”的选择；没有选过的按是否为当前账户决定
    var menuBar: [String: Bool] = [:]
    var cursor: [Saved] = []
    /// 某个目录里的账户是从什么时候开始使用的，用来排除切换账户之前的日志
    var seen: [String: Seen] = [:]
    /// 已经默认开启过登录时启动。之后以用户的选择为准。必须可选，否则旧设置无法解码
    var loginItemSet: Bool?
    /// 界面语言；nil 为默认的英文
    var language: Language?
    /// Automatic checks are on by default. Keep the last result across restarts.
    var checksForUpdates: Bool?
    var lastUpdateCheck: Date?
    var latestRelease: UpdateChecker.Release?
    /// Token counting is on by default.
    var countsTokens: Bool?
    /// 手动填写过密钥的账户，密钥本身在钥匙串里
    var keys: [SavedKey]?

    private static let path = Paths.support + "/settings.json"
    static func load() -> Settings {
        FileManager.default.contents(atPath: path).flatMap { try? JSONDecoder().decode(Settings.self, from: $0) } ?? Settings()
    }
    func save() { if let data = try? JSONEncoder().encode(self) { writePrivate(data, to: Self.path) } }

    /// Account directories created by QuotaKite.
    static func addedHomes(_ provider: Provider) -> [String] {
        let root = Paths.accounts(provider)
        return ((try? FileManager.default.contentsOfDirectory(atPath: root)) ?? [])
            .filter { !$0.hasPrefix(".") }.sorted().map { root + "/" + $0 }
    }
}

/// 上次的读数，启动时先显示。只含百分比和重置时间。
enum Cache {
    private static let path = Paths.support + "/cache.json"
    static func load() -> [String: Reading] {
        FileManager.default.contents(atPath: path).flatMap { try? JSONDecoder().decode([String: Reading].self, from: $0) } ?? [:]
    }
    static func save(_ readings: [String: Reading]) {
        if let data = try? JSONEncoder().encode(readings) { writePrivate(data, to: path) }
    }
}
