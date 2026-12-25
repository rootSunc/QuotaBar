import Foundation

enum Paths {
    static let home = NSHomeDirectory()
    static let support = home + "/Library/Application Support/QuotaBar"
    /// Claude Code 插件写入实时额度的目录
    static let claudeLive = support + "/claude"
    static func accounts(_ provider: Provider) -> String { support + "/accounts/" + provider.rawValue }
}

/// 写入只有本人可读的文件
func writePrivate(_ data: Data, to path: String) {
    let fm = FileManager.default
    try? fm.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    let temp = path + ".tmp"
    guard fm.createFile(atPath: temp, contents: data, attributes: [.posixPermissions: 0o600]) else { return }
    if rename(temp, path) != 0 { try? fm.removeItem(atPath: temp) }
}

struct Settings: Codable {
    struct Saved: Codable { var id: String; var label: String }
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

    private static let path = Paths.support + "/settings.json"
    static func load() -> Settings {
        FileManager.default.contents(atPath: path).flatMap { try? JSONDecoder().decode(Settings.self, from: $0) } ?? Settings()
    }
    func save() { if let data = try? JSONEncoder().encode(self) { writePrivate(data, to: Self.path) } }

    /// 用户在 QuotaBar 里添加的账户目录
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
