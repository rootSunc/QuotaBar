import Foundation

/// Kiro。只读 kiro-cli 自己保存的登录，续期由它完成。
struct KiroSource: Source {
    private static let database = Paths.home + "/Library/Application Support/kiro-cli/data.sqlite3"
    var maxAge: TimeInterval { 1800 }

    private static func login() -> JSON? {
        ["kirocli:odic:token", "kirocli:social:token"].lazy
            .compactMap { json(SQLite.values(database, "SELECT value FROM auth_kv WHERE key = '\($0)'")?.first) }
            .first { $0["access_token"] is String }
    }

    func discover(_ settings: Settings) -> [Account] {
        Self.login() == nil ? [] : [Account(provider: .kiro, id: "default", label: L("Default account", "默认账户"), home: nil, isCurrent: true)]
    }

    /// 接口地址由 profile 所在区域决定；不认识的区域不发送
    static func endpoint(_ arn: String?) -> String? {
        guard let arn else { return "https://codewhisperer.us-east-1.amazonaws.com/" }
        let parts = arn.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count > 3 else { return nil }
        return ["us-east-1": "https://codewhisperer.us-east-1.amazonaws.com/", "eu-central-1": "https://q.eu-central-1.amazonaws.com/"][String(parts[3])]
    }

    func remote(_ account: Account) -> FetchResult {
        guard let login = Self.login(), let token = login["access_token"] as? String else { return .failed(.signedOut) }
        if let expires = isoDate(login["expires_at"]), expires <= Date() { return .failed(.renew("kiro-cli")) }
        let arn = json(SQLite.values(Self.database, "SELECT value FROM state WHERE key = 'api.codewhisperer.profile'")?.first)?["arn"] as? String
        guard let url = Self.endpoint(arn), let body = try? JSONSerialization.data(withJSONObject: arn.map { ["profileArn": $0] } ?? [:]) else { return .failed(.badFormat) }
        let response = HTTP.send(url, method: "POST", headers: ["Authorization": "Bearer " + token, "Content-Type": "application/x-amz-json-1.0",
                                                                "X-Amz-Target": "AmazonCodeWhispererService.GetUsageLimits"], body: body)
        guard response.status == 200 else { return HTTP.failure(response) }
        guard let reading = Self.parse(json(response.body), at: Date()) else { return .failed(.badFormat) }
        return .ok(reading)
    }

    static func parse(_ root: JSON?, at: Date) -> Reading? {
        func value(_ item: JSON, _ name: String) -> Double? { number(item[name + "WithPrecision"]) ?? number(item[name]) }
        guard let credit = (root?["usageBreakdownList"] as? [JSON])?.first(where: { $0["resourceType"] as? String == "CREDIT" }),
              let total = value(credit, "currentUsage"), let limit = value(credit, "usageLimit") else { return nil }
        // 总用量里含超额部分和赠送额度，分别减去和计入上限
        let used = total - (value(credit, "currentOverages") ?? 0)
        let capacity = limit + (credit["bonuses"] as? [JSON] ?? []).compactMap { value($0, "usageLimit") }.reduce(0, +)
        guard capacity > 0 else { return nil }
        let title = (root?["subscriptionInfo"] as? JSON)?["subscriptionTitle"] as? String
        return Reading(windows: [Window(kind: .monthly, used: min(100, max(0, used / capacity * 100)), resetsAt: epochDate(credit["nextDateReset"] ?? root?["nextDateReset"]))],
                       at: at, plan: title?.replacingOccurrences(of: "KIRO ", with: "").capitalized)
    }
}
