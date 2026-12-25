import Foundation

/// Prefer readings from the Claude Code plugin and fall back to the official CLI cache.
struct ClaudeSource: Source {
    var watched: [String] { [Paths.claudeLive] }
    var maxAge: TimeInterval { 1800 }

    private func config(_ account: Account) -> JSON? {
        json(FileManager.default.contents(atPath: (account.home ?? Paths.home) + "/.claude.json"))
    }

    func discover(_ settings: Settings) -> [Account] {
        unique(([nil] + Settings.addedHomes(.claude)).compactMap { home in
            autoreleasepool {
                let path = (home ?? Paths.home) + "/.claude.json"
                guard let login = json(FileManager.default.contents(atPath: path))?["oauthAccount"] as? JSON,
                      let user = login["accountUuid"] as? String else { return nil }
                let id = user + "_" + (login["organizationUuid"] as? String ?? "")
                return Account(provider: .claude, id: id, label: login["emailAddress"] as? String ?? "", home: home, isCurrent: home == nil)
            }
        })
    }

    func local(_ account: Account, _ settings: Settings, changed: Set<String>?) -> Reading? {
        let config = autoreleasepool { self.config(account) }
        let cached = config.flatMap { Self.parseCache($0, accountID: account.id) }
        let path = Paths.claudeLive + "/" + account.id + ".json"
        var live: Reading?
        if let modified = (try? FileManager.default.attributesOfItem(atPath: path))?[.modificationDate] as? Date {
            live = Self.parseLive(FileManager.default.contents(atPath: path), at: modified)
            live?.plan = Self.plan(config)
        }
        return [live, cached].compactMap { $0 }.max { $0.at < $1.at }
    }

    func remote(_ account: Account) -> FetchResult {
        guard let claude = Tool.find("claude") else { return .failed(.missingTool("claude")) }
        let started = Date()
        // /usage 不消耗额度，并由 CLI 自己续期登录；不加载用户设置，因此不会触发用户的 hooks 和插件
        let result = Tool.run(claude, ["-p", "/usage", "--setting-sources", "", "--strict-mcp-config", "--no-session-persistence", "--output-format", "json"],
                              env: account.home.map { ["CLAUDE_CONFIG_DIR": $0] } ?? [:], timeout: 30)
        guard let result, result.status == 0, json(result.output)?["is_error"] as? Bool != true else { return .failed(.queryFailed) }
        if let config = config(account), let reading = Self.parseCache(config, accountID: account.id), reading.at > started.addingTimeInterval(-60) { return .ok(reading) }
        return .failed(.limited, retryAfter: 3600)
    }

    static func plan(_ config: JSON?) -> String? {
        ((config?["oauthAccount"] as? JSON)?["organizationType"] as? String)?.replacingOccurrences(of: "claude_", with: "").capitalized
    }

    static func parseLive(_ data: Data?, at: Date) -> Reading? {
        let windows = (json(data)?["windows"] as? [JSON] ?? []).compactMap { item -> Window? in
            guard let used = number(item["percentUsed"]) else { return nil }
            switch item["kind"] as? String {
            case "five_hour": return Window(kind: .fiveHour, used: used, resetsAt: isoDate(item["resetsAt"]))
            case "seven_day": return Window(kind: .weekly, used: used, resetsAt: isoDate(item["resetsAt"]))
            default: return nil
            }
        }
        return windows.isEmpty ? nil : Reading(windows: windows, at: at)
    }

    static func parseCache(_ config: JSON, accountID: String) -> Reading? {
        guard let cache = config["cachedUsageUtilization"] as? JSON, let at = number(cache["fetchedAtMs"]),
              let user = cache["accountUuid"] as? String, accountID.hasPrefix(user),
              let usage = cache["utilization"] as? JSON else { return nil }
        let windows = [("five_hour", Window.Kind.fiveHour), ("seven_day", .weekly)].compactMap { key, kind -> Window? in
            guard let item = usage[key] as? JSON, let used = number(item["utilization"]) else { return nil }
            return Window(kind: kind, used: used, resetsAt: isoDate(item["resets_at"]))
        }
        return windows.isEmpty ? nil : Reading(windows: windows, at: Date(timeIntervalSince1970: at / 1000), plan: plan(config))
    }
}
