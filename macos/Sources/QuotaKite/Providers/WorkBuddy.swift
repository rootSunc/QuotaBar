import Foundation

/// 腾讯 WorkBuddy 和同系的 CodeBuddy CLI。只读登录文件，从不续期：替它续期会让官方工具掉线。
/// WorkBuddy 5.6 encrypts sign-ins, so only token counts are available. CodeBuddy CLI also provides quota data.
struct WorkBuddySource: Source {
    static let hosts = ["www.codebuddy.cn", "www.codebuddy.ai"]
    private static let shared = Paths.home + "/Library/Application Support/CodeBuddyExtension/Data/Public/auth/"
    private static let cli = shared + "Tencent-Cloud.coding-copilot.info"
    var maxAge: TimeInterval { 900 }

    /// 退出登录后文件还在，旁边会多一个 .logged-out
    private static func login(_ paths: [String]) -> JSON? {
        paths.lazy.filter { !FileManager.default.fileExists(atPath: $0 + ".logged-out") }.compactMap { json(FileManager.default.contents(atPath: $0)) }.first { user($0) != nil }
    }
    static func user(_ login: JSON) -> String? { ((login["account"] as? JSON)?["uid"] as? String).flatMap { $0.isEmpty ? nil : $0 } }

    func discover(_ settings: Settings) -> [Account] {
        let places = [("workbuddy", "WorkBuddy", [Paths.home + "/.workbuddy/auth/workbuddy-desktop.info", Self.shared + "workbuddy-desktop.info"]),
                      ("workbuddy-ai", L("WorkBuddy International", "WorkBuddy 国际版"), [Paths.home + "/.workbuddy-ai/auth/workbuddy-desktop-ai.info", Self.shared + "workbuddy-desktop-ai.info"]),
                      ("codebuddy", "CodeBuddy", [Self.cli])]
        return places.compactMap { kind, label, paths in
            Self.login(paths).flatMap(Self.user).map { Account(provider: .workBuddy, id: kind + "_" + $0, label: label, home: nil, isCurrent: true) }
        }
    }

    func remote(_ account: Account) -> FetchResult {
        guard account.id.hasPrefix("codebuddy_") else { return .failed(.tokensOnly, retryAfter: 86400) }
        guard let login = Self.login([Self.cli]), let user = Self.user(login), account.id == "codebuddy_" + user, let auth = login["auth"] as? JSON else { return .failed(.signedOut) }
        // 企业版是另一个接口；加密的登录和不认识的域名也不查
        guard (login["account"] as? JSON)?["enterpriseId"] as? String ?? "" == "", let token = auth["accessToken"] as? String,
              let host = auth["domain"] as? String, Self.hosts.contains(host) else { return .failed(.tokensOnly, retryAfter: 86400) }
        if let expires = number(auth["expiresAt"]), expires / 1000 <= Date().timeIntervalSince1970 { return .failed(.renew("CodeBuddy")) }
        let response = HTTP.send("https://\(host)/billing/meter/get-user-resource-summary", method: "POST",
                                 headers: ["Authorization": "Bearer " + token, "X-User-Id": user, "X-Domain": host, "X-Product": "SaaS", "Accept": "application/json", "Content-Type": "application/json"], body: Data("{}".utf8))
        guard response.status == 200 else { return HTTP.failure(response) }
        guard let reading = Self.parse(json(response.body), at: Date()) else { return .failed(.badFormat) }
        return .ok(reading)
    }

    /// 各资源包的 credits 合计。这个接口不含重置时间
    static func parse(_ root: JSON?, at: Date) -> Reading? {
        guard number(root?["code"]) == 0, let data = root?["data"] as? JSON, let packages = data["Packages"] as? [JSON] else { return nil }
        let total = packages.compactMap { number($0["CycleTotalCapacity"]) }.reduce(0, +)
        let used = packages.compactMap { item in number(item["CycleUsedCapacity"]) ?? number(item["CycleTotalCapacity"]).flatMap { total in number(item["CycleRemainCapacity"]).map { total - $0 } } }
        guard total > 0, used.count == packages.count else { return nil }
        return Reading(windows: [Window(kind: .other, used: used.reduce(0, +) / total * 100)], at: at, plan: data["SubscriptionPackageName"] as? String)
    }
}
