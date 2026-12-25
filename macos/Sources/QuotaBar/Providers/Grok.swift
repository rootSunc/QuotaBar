import Foundation

/// Grok Build CLI。先用它保存的登录查询额度；登录过期时运行官方 `grok usage`，由 CLI 自己续期。
struct GrokSource: Source {
    var maxAge: TimeInterval { 900 }

    private static func login() -> JSON? {
        login(json(FileManager.default.contents(atPath: Paths.home + "/.grok/auth.json")))
    }

    /// 文件以登录方式为键；新的 OIDC 登录优先于旧的会话登录
    static func login(_ file: JSON?) -> JSON? {
        (file ?? [:]).sorted { ($0.key.hasPrefix("https://auth.x.ai") ? 0 : 1, $0.key) < ($1.key.hasPrefix("https://auth.x.ai") ? 0 : 1, $1.key) }
            .compactMap { $0.value as? JSON }.first { ($0["key"] as? String)?.isEmpty == false }
    }

    func discover(_ settings: Settings) -> [Account] {
        guard let login = Self.login() else { return [] }
        let email = login["email"] as? String ?? ""
        return [Account(provider: .grok, id: login["user_id"] as? String ?? (email.isEmpty ? "default" : email), label: email, home: nil, isCurrent: true)]
    }

    func remote(_ account: Account) -> FetchResult {
        guard let login = Self.login(), let token = login["key"] as? String else { return .failed(.signedOut) }
        if isoDate(login["expires_at"]).map({ $0 > Date() }) ?? true {
            let response = HTTP.send("https://cli-chat-proxy.grok.com/v1/billing?format=credits",
                                     headers: ["Authorization": "Bearer " + token, "x-xai-token-auth": "xai-grok-cli", "Accept": "application/json"])
            if let reading = Self.parse(billing: json(response.body), at: Date()), response.status == 200 { return .ok(reading) }
            if response.status != 200, response.status != 401, response.status != 403 { return HTTP.failure(response) }
        }
        guard let grok = Tool.find("grok") else { return .failed(.renew("Grok")) }
        guard let result = Tool.run(grok, ["usage", "--json"], timeout: 15), result.status == 0,
              let reading = Self.parse(command: json(result.output), at: Date()) else { return .failed(.renew("Grok")) }
        return .ok(reading)
    }

    static func parse(billing root: JSON?, at: Date) -> Reading? {
        guard let config = root?["config"] as? JSON else { return nil }
        let period = config["currentPeriod"] as? JSON
        let start = isoDate(period?["start"]) ?? isoDate(config["billingPeriodStart"]), end = isoDate(period?["end"]) ?? isoDate(config["billingPeriodEnd"])
        var used = number(config["creditUsagePercent"])
        if used == nil, let spent = number((config["onDemandUsed"] as? JSON)?["val"]), let cap = number((config["onDemandCap"] as? JSON)?["val"]), cap > 0 { used = spent / cap * 100 }
        // 只有周期、没有百分比时用量未知，不能当作 0%
        guard let used else { return nil }
        let kind = start.flatMap { start in end.map { windowKind(seconds: $0.timeIntervalSince(start)) } } ?? .other
        return Reading(windows: [Window(kind: kind, used: used, resetsAt: end)], at: at)
    }

    static func parse(command root: JSON?, at: Date) -> Reading? {
        guard root?["status"] as? String == "ok", let used = number(root?["usedPercent"]), root?["partialFailure"] is NSNull? else { return nil }
        let kind: Window.Kind = switch root?["period"] as? String { case "weekly": .weekly; case "monthly": .monthly; default: .other }
        return Reading(windows: [Window(kind: kind, used: used, resetsAt: isoDate(root?["resetsAt"]))], at: at, plan: root?["plan"] as? String)
    }
}
