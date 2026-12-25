import CryptoKit
import Foundation

/// GLM Coding Plan（Z.ai 和智谱）。它没有自己的 CLI，密钥取自 OpenCode 或 Claude Code 的设置。
struct GLMSource: Source {
    struct Login: Equatable { var key: String; var host: String; var label: String }
    static let hosts = ["api.z.ai", "open.bigmodel.cn"]
    var maxAge: TimeInterval { 900 }

    static func logins() -> [Login] {
        let openCode = zip(["zai-coding-plan", "zhipuai-coding-plan"], hosts).compactMap { name, host in OpenCode.key([name]).map { Login(key: $0, host: host, label: "OpenCode") } }
        return openCode + [claude(json(FileManager.default.contents(atPath: Paths.home + "/.claude/settings.json")))].compactMap { $0 }
    }

    /// Claude Code 改用 GLM 时，设置里的地址指向 GLM。只认官方域名，密钥不会发到别处
    static func claude(_ settings: JSON?) -> Login? {
        guard let env = settings?["env"] as? JSON, let base = env["ANTHROPIC_BASE_URL"] as? String, let url = URL(string: base), url.scheme == "https",
              let host = hosts.first(where: { $0 == url.host }),
              let key = env["ANTHROPIC_AUTH_TOKEN"] as? String ?? env["ANTHROPIC_API_KEY"] as? String, !key.isEmpty else { return nil }
        return Login(key: key, host: host, label: "Claude Code")
    }

    /// 用密钥的摘要区分账户，密钥本身不落盘
    static func id(_ login: Login) -> String { SHA256.hash(data: Data(login.key.utf8)).prefix(6).map { String(format: "%02x", $0) }.joined() }

    func discover(_ settings: Settings) -> [Account] {
        let found = unique(Self.logins().map { Account(provider: .glm, id: Self.id($0), label: $0.label, home: nil, isCurrent: false) })
        return found.enumerated().map { index, account in var account = account; account.isCurrent = index == 0; return account } + KeyStore.accounts(.glm, settings)
    }

    func remote(_ account: Account) -> FetchResult {
        let saved = KeyStore.owns(account) ? KeyStore.host(account).flatMap { host in Self.hosts.contains(host) ? KeyStore.read(account).map { Login(key: $0, host: host, label: "") } : nil } : nil
        guard let login = saved ?? Self.logins().first(where: { Self.id($0) == account.id }) else { return .failed(.signedOut) }
        let response = HTTP.send("https://\(login.host)/api/monitor/usage/quota/limit", headers: ["Authorization": "Bearer " + login.key, "Accept": "application/json"])
        guard response.status == 200 else { return HTTP.failure(response) }
        let root = json(response.body)
        if let reading = Self.parse(root, at: Date()) { return .ok(reading) }
        // 出错时状态码仍是 200，原因在 code 里
        return .failed([401, 1000, 1001, 1002, 1003].contains(number(root?["code"])) ? .signedOut : root?["success"] as? Bool == true ? .noPlan : .badFormat)
    }

    static func parse(_ root: JSON?, at: Date) -> Reading? {
        guard let data = root?["data"] as? JSON else { return nil }
        let windows = (data["limits"] as? [JSON] ?? []).compactMap { item -> Window? in
            guard let type = item["type"] as? String, let percent = number(item["percentage"]), let unit = number(item["unit"]), let count = number(item["number"]) else { return nil }
            let limit = number(item["usage"]) ?? 0, reset = number(item["nextResetTime"]).map { Date(timeIntervalSince1970: $0 / 1000) }
            let used = limit > 0 ? number(item["currentValue"]).map { $0 / limit * 100 } ?? percent : percent
            if type == "TIME_LIMIT" { return Window(kind: .monthly, group: "MCP", used: used, resetsAt: reset) }
            guard ["TOKENS_LIMIT", "CREDIT_LIMIT"].contains(type) else { return nil }
            let seconds: [Double: Double] = [1: 86400, 3: 3600, 5: 60, 6: 7 * 86400]
            return Window(kind: windowKind(seconds: count * (seconds[unit] ?? 0)), used: used, resetsAt: reset)
        }
        return windows.isEmpty ? nil : Reading(windows: windows, at: at, plan: (data["planName"] as? String ?? data["level"] as? String)?.capitalized)
    }
}
