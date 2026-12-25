import Foundation

/// 通过官方 `agy usage` 查询。多账户靠各自独立的 HOME 隔离。
struct AntigravitySource: Source {
    var watched: [String] { ([Paths.home] + Settings.addedHomes(.antigravity)).map { $0 + "/.gemini/antigravity-cli/conversations" } }
    var eventGap: TimeInterval? { 120 }
    var maxAge: TimeInterval { 1800 }
    var writesWhenQueried: Bool { true }

    static func environment(_ home: String?) -> [String: String] {
        var env = ["AGY_CLI_DISABLE_AUTO_UPDATE": "true"]
        if let home { env["HOME"] = home; env["AGY_CLI_FORCE_FILE_TOKEN_STORAGE"] = "true" }
        return env
    }

    func discover(_ settings: Settings) -> [Account] {
        guard Tool.find("agy") != nil else { return [] }
        // agy 不提供账户信息，只能以目录作为标识
        return ([nil] + Settings.addedHomes(.antigravity)).compactMap { home in
            guard FileManager.default.fileExists(atPath: (home ?? Paths.home) + "/.gemini/antigravity-cli") else { return nil }
            let id = home.map { ($0 as NSString).lastPathComponent } ?? "default"
            return Account(provider: .antigravity, id: id, label: home == nil ? L("Default account", "默认账户") : L("Account ", "账户 ") + id, home: home, isCurrent: home == nil)
        }
    }

    func remote(_ account: Account) -> FetchResult {
        guard let agy = Tool.find("agy") else { return .failed(.missingTool("agy")) }
        let result = Tool.run(agy, ["usage", "--output-format", "json"], env: Self.environment(account.home), timeout: 30)
        guard let result, result.status == 0 else { return .failed(.queryFailed) }
        guard let reading = Self.parse(json(result.output), at: Date()) else { return .failed(.badFormat) }
        return .ok(reading)
    }

    static func parse(_ root: JSON?, at: Date) -> Reading? {
        let groups = ((root?["command"] as? JSON)?["data"] as? JSON)?["groups"] as? [JSON] ?? []
        let windows = groups.flatMap { group -> [Window] in
            let name = (group["name"] as? String ?? "").hasPrefix("Gemini") ? "Gemini" : "Claude/GPT"
            return (group["buckets"] as? [JSON] ?? []).compactMap { bucket in
                guard let left = number(bucket["remaining_fraction"]) else { return nil }
                return Window(kind: bucket["window"] as? String == "5h" ? .fiveHour : .weekly, group: name, used: (1 - left) * 100, resetsAt: isoDate(bucket["reset_time"]))
            }
        }
        return windows.isEmpty ? nil : Reading(windows: windows, at: at)
    }
}
