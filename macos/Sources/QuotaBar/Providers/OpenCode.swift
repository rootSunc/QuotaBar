import Foundation

/// OpenCode 保存的登录。新版在数据库里，旧版在 auth.json。
enum OpenCode {
    private static let folder = Paths.home + "/.local/share/opencode"

    /// 按给出的顺序找第一个可用的密钥。`legacy` 是旧版 auth.json 里可接受的名称，默认相同
    static func key(_ names: [String], legacy: [String]? = nil) -> String? {
        // 有新表时以它为准：旧文件里可能还留着已退出的登录
        let list = names.map { "'\($0)'" }.joined(separator: ",")
        if let rows = SQLite.values(folder + "/opencode.db", "SELECT json_object('name', integration_id, 'value', json(value)) FROM credential WHERE active = 1 AND integration_id IN (\(list))") {
            let found = rows.compactMap { json($0) }
            return names.lazy.compactMap { name in secret(found.first { $0["name"] as? String == name }?["value"] as? JSON) }.first
        }
        let file = json(FileManager.default.contents(atPath: folder + "/auth.json"))
        return (legacy ?? names).lazy.compactMap { secret(file?[$0] as? JSON) }.first
    }

    static func secret(_ entry: JSON?, now: Date = Date()) -> String? {
        switch entry?["type"] as? String {
        case "api", "key": return entry?["key"] as? String
        case "oauth":
            guard let expires = number(entry?["expires"]), expires / 1000 > now.timeIntervalSince1970 else { return nil }
            return entry?["access"] as? String
        default: return nil
        }
    }
}

/// OpenCode Go 订阅
struct OpenCodeGoSource: Source {
    var maxAge: TimeInterval { 900 }

    private static func key() -> String? { OpenCode.key(["opencode-go", "opencode"], legacy: ["opencode-go"]) }

    func discover(_ settings: Settings) -> [Account] {
        (Self.key() == nil ? [] : [Account(provider: .openCodeGo, id: "default", label: L("Default account", "默认账户"), home: nil, isCurrent: true)]) + KeyStore.accounts(.openCodeGo, settings)
    }

    func remote(_ account: Account) -> FetchResult {
        guard let key = KeyStore.owns(account) ? KeyStore.read(account) : Self.key() else { return .failed(.signedOut) }
        let response = HTTP.send("https://opencode.ai/zen/go/v1/usage", headers: ["Authorization": "Bearer " + key, "Accept": "application/json"])
        guard response.status == 200 else { return HTTP.failure(response) }
        guard let reading = Self.parse(json(response.body), at: Date()) else { return .failed(.badFormat) }
        return .ok(reading)
    }

    static func parse(_ root: JSON?, at: Date) -> Reading? {
        let usage = root?["usage"] as? JSON
        let windows = [("rolling", Window.Kind.fiveHour), ("weekly", .weekly), ("monthly", .monthly)].compactMap { name, kind -> Window? in
            guard let item = usage?[name] as? JSON, let used = number(item["percent"]) else { return nil }
            return Window(kind: kind, used: used, resetsAt: isoDate(item["resetsAt"]))
        }
        return windows.isEmpty ? nil : Reading(windows: windows, at: at)
    }
}
