import Foundation

/// Kimi Code。优先用官方 CLI 的登录，其次用 OpenCode 里保存的 Kimi Code 密钥。
struct KimiSource: Source {
    var maxAge: TimeInterval { 900 }

    private static func login() -> JSON? {
        json(FileManager.default.contents(atPath: Paths.home + "/.kimi-code/credentials/kimi-code.json"))
    }

    func discover(_ settings: Settings) -> [Account] { detected() + KeyStore.accounts(.kimi, settings) }

    private func detected() -> [Account] {
        if let token = Self.login()?["access_token"] as? String {
            let claims = jwtClaims(token)
            return [Account(provider: .kimi, id: claims?["user_id"] as? String ?? claims?["sub"] as? String ?? "default", label: L("Default account", "默认账户"), home: nil, isCurrent: true)]
        }
        return OpenCode.key(["kimi-for-coding"]) == nil ? [] : [Account(provider: .kimi, id: "opencode", label: "OpenCode", home: nil, isCurrent: true)]
    }

    func remote(_ account: Account) -> FetchResult {
        let token: String
        if KeyStore.owns(account) {
            guard let key = KeyStore.read(account) else { return .failed(.signedOut) }
            token = key
        } else if account.id == "opencode" {
            guard let key = OpenCode.key(["kimi-for-coding"]) else { return .failed(.signedOut) }
            token = key
        } else {
            guard let login = Self.login(), let access = login["access_token"] as? String else { return .failed(.signedOut) }
            // token 约 15 分钟过期。refresh token 只能用一次，替 CLI 续期会让它掉线
            if let expires = epochDate(login["expires_at"]), expires <= Date() { return .failed(.renew("Kimi Code")) }
            token = access
        }
        let response = HTTP.send("https://api.kimi.com/coding/v1/usages", headers: ["Authorization": "Bearer " + token, "Accept": "application/json"])
        guard response.status == 200 else { return HTTP.failure(response) }
        guard let reading = Self.parse(json(response.body), at: Date()) else { return .failed(.badFormat) }
        return .ok(reading)
    }

    /// 新格式给比例（usages），旧格式给次数（limits 为 5 小时，usage 为每周）
    static func parse(_ root: JSON?, at: Date) -> Reading? {
        var windows: [Window] = []
        func add(_ kind: Window.Kind, _ pool: String, _ count: JSON?) {
            if let pool = (root?["usages"] as? JSON)?[pool] as? JSON, let ratio = number(pool["used_ratio"]), ratio >= 0 {
                windows.append(Window(kind: kind, used: ratio * 100, resetsAt: isoDate(pool["reset_time"])))
            } else if let count, let limit = number(count["limit"]), limit > 0, let used = number(count["used"]) ?? number(count["remaining"]).map({ limit - $0 }) {
                let reset = ["resetTime", "resetAt", "reset_time", "reset_at"].lazy.compactMap { isoDate(count[$0]) }.first
                windows.append(Window(kind: kind, used: used / limit * 100, resetsAt: reset))
            }
        }
        let rate = (root?["limits"] as? [JSON])?.first { item in
            let window = item["window"] as? JSON
            return number(window?["duration"]) == 300 && (window?["timeUnit"] as? String)?.hasSuffix("MINUTE") == true
        }
        add(.fiveHour, "limit_5h", rate?["detail"] as? JSON)
        add(.weekly, "limit_7d", root?["usage"] as? JSON)
        add(.monthly, "limit_month_total", nil)
        return windows.isEmpty ? nil : Reading(windows: windows, at: at)
    }
}
