import Foundation

/// 每轮对话都会把额度写进会话日志，读日志末尾即可；日志太旧时用 `codex app-server` 查询。
struct CodexSource: Source {
    var watched: [String] { [root(nil) + "/sessions"] + Settings.addedHomes(.codex).map { $0 + "/sessions" } }
    var maxAge: TimeInterval { 900 }

    private func root(_ home: String?) -> String { home ?? Paths.home + "/.codex" }

    func discover(_ settings: Settings) -> [Account] {
        unique(([nil] + Settings.addedHomes(.codex)).compactMap { home in
            guard let tokens = json(FileManager.default.contents(atPath: root(home) + "/auth.json"))?["tokens"] as? JSON,
                  let id = tokens["account_id"] as? String else { return nil }
            let claims = (tokens["id_token"] as? String).flatMap(jwtClaims)
            // 同一工作区里可以有多个用户，额度按用户算
            let user = (claims?["https://api.openai.com/auth"] as? JSON)?["chatgpt_user_id"] as? String
            return Account(provider: .codex, id: id + (user.map { "_" + $0 } ?? ""), label: claims?["email"] as? String ?? "", home: home, isCurrent: home == nil)
        })
    }

    func local(_ account: Account, _ settings: Settings, changed: Set<String>?) -> Reading? {
        let since = settings.seen[root(account.home)].flatMap { $0.id == account.id ? $0.since : nil } ?? .distantPast
        var best: Reading?
        // 一天可能有上千个日志，有变化通知时只读变化的那几个
        let sessions = resolved(root(account.home) + "/sessions")
        let logs = changed.map { paths in paths.filter { $0.hasPrefix(sessions + "/") && $0.hasSuffix(".jsonl") }.compactMap { path in modified(path).map { (path, $0) } }.sorted { $0.1 > $1.1 } }
        for (path, modified) in logs ?? recentLogs(sessions) {
            if let best, modified <= best.at { break }
            autoreleasepool {
                if let reading = Self.tail(path), reading.at >= since, reading.at > (best?.at ?? .distantPast) { best = reading }
            }
        }
        return best
    }

    /// 最近 8 天里最后写入的几个日志，新的在前
    private func recentLogs(_ sessions: String) -> [(String, Date)] {
        let calendar = Calendar(identifier: .gregorian)
        var files: [(String, Date)] = []
        for back in 0..<8 where files.count < 6 {
            let day = calendar.dateComponents([.year, .month, .day], from: Date(timeIntervalSinceNow: Double(-back) * 86400))
            let folder = String(format: "%@/%04d/%02d/%02d", sessions, day.year!, day.month!, day.day!)
            for file in (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? [] where file.hasSuffix(".jsonl") {
                let path = folder + "/" + file
                if let modified = modified(path) { files.append((path, modified)) }
            }
        }
        return Array(files.sorted { $0.1 > $1.1 }.prefix(6))
    }

    private static func tail(_ path: String) -> Reading? {
        guard let file = FileHandle(forReadingAtPath: path) else { return nil }
        defer { try? file.close() }
        let size = (try? file.seekToEnd()) ?? 0
        for length in [UInt64(65536), 524288] {
            try? file.seek(toOffset: size > length ? size - length : 0)
            if let data = try? file.readToEnd(), let reading = lastReading(in: data) { return reading }
            if size <= length { break }
        }
        return nil
    }

    /// 从后往前找最后一条 Codex 主额度；其他模型的单独额度跳过
    static func lastReading(in data: Data) -> Reading? {
        let marker = Data("\"rate_limits\":{".utf8)
        var end = data.endIndex
        while let hit = data[..<end].range(of: marker, options: .backwards) {
            let start = data[..<hit.lowerBound].lastIndex(of: 10).map { $0 + 1 } ?? data.startIndex
            let stop = data[hit.upperBound...].firstIndex(of: 10) ?? data.endIndex
            if let line = json(Data(data[start..<stop])), let at = isoDate(line["timestamp"]),
               let limits = (line["payload"] as? JSON)?["rate_limits"] as? JSON,
               ["codex", nil].contains(limits["limit_id"] as? String), let reading = parse(limits, at: at) { return reading }
            end = start
        }
        return nil
    }

    /// 日志用下划线命名，app-server 用驼峰命名
    static func parse(_ limits: JSON, at: Date) -> Reading? {
        let windows = ["primary", "secondary"].compactMap { limits[$0] as? JSON }.compactMap { item -> Window? in
            guard let used = number(item["used_percent"] ?? item["usedPercent"]) else { return nil }
            let minutes = number(item["window_minutes"] ?? item["windowDurationMins"]) ?? 0
            return Window(kind: windowKind(seconds: minutes * 60), used: used, resetsAt: epochDate(item["resets_at"] ?? item["resetsAt"]))
        }
        let plan = (limits["plan_type"] ?? limits["planType"]) as? String
        return windows.isEmpty ? nil : Reading(windows: windows, at: at, plan: plan?.capitalized)
    }

    func remote(_ account: Account) -> FetchResult {
        guard let codex = Tool.find("codex") else { return .failed(.missingTool("codex")) }
        let input = """
        {"id":1,"method":"initialize","params":{"clientInfo":{"name":"quota-reader","version":"1"}}}
        {"method":"initialized"}
        {"id":2,"method":"account/rateLimits/read"}

        """
        var answer: JSON?
        _ = Tool.run(codex, ["-s", "read-only", "-a", "never", "app-server"], env: account.home.map { ["CODEX_HOME": $0] } ?? [:], input: input, timeout: 15) { data in
            guard data.last == 10 else { return false }
            answer = data.split(separator: 10).lazy.compactMap { json(Data($0)) }.first { number($0["id"]) == 2 }
            return answer != nil
        }
        guard let answer else { return .failed(.timeout) }
        guard let limits = (answer["result"] as? JSON)?["rateLimits"] as? JSON, let reading = Self.parse(limits, at: Date()) else {
            return .failed(.queryFailed)
        }
        return .ok(reading)
    }
}
