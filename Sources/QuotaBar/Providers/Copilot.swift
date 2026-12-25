import Foundation

/// `gh` 自带多用户，逐个取 token 查询。
struct CopilotSource: Source {
    var watched: [String] { [] }
    var maxAge: TimeInterval { 1800 }

    func discover(_ settings: Settings) -> [Account] {
        let file = try? String(contentsOfFile: Paths.home + "/.config/gh/hosts.yml", encoding: .utf8)
        let (users, active) = Self.parseHosts(file ?? "")
        return users.map { Account(provider: .copilot, id: $0, label: $0, home: nil, isCurrent: $0 == active) }
    }

    /// 只取 github.com 下的用户名
    static func parseHosts(_ text: String) -> (users: [String], active: String?) {
        var inHost = false, usersIndent: Int?, userIndent: Int?, users: [String] = [], active: String?
        for line in text.split(separator: "\n") {
            let indent = line.prefix { $0 == " " }.count, body = line.dropFirst(indent)
            if body.isEmpty || body.hasPrefix("#") { continue }
            if indent == 0 { inHost = body == "github.com:"; usersIndent = nil; continue }
            guard inHost else { continue }
            if let limit = usersIndent {
                if indent > limit {
                    if userIndent == nil { userIndent = indent }
                    if indent == userIndent, let colon = body.firstIndex(of: ":") { users.append(String(body[..<colon])) }
                    continue
                }
                usersIndent = nil
            }
            if body == "users:" { usersIndent = indent; userIndent = nil }
            else if body.hasPrefix("user: ") { active = String(body.dropFirst(6)) }
        }
        if let active, !users.contains(active) { users.insert(active, at: 0) }
        return (users, active)
    }

    func remote(_ account: Account) -> FetchResult {
        guard let gh = Tool.find("gh") else { return .failed("未找到 gh 命令") }
        guard let result = Tool.run(gh, ["auth", "token", "--hostname", "github.com", "--user", account.id], timeout: 15), result.status == 0,
              let token = String(data: result.output, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !token.isEmpty else {
            return .failed("登录已失效，请重新登录")
        }
        let response = HTTP.send("https://api.github.com/copilot_internal/user", headers: ["Authorization": "Bearer " + token, "Accept": "application/json"])
        if response.status == 404 { return .failed("该账户没有 Copilot", retryAfter: 86400) }
        guard response.status == 200 else { return HTTP.failure(response) }
        guard let reading = Self.parse(json(response.body), at: Date()) else { return .failed("返回格式有变化") }
        return .ok(reading)
    }

    static func parse(_ root: JSON?, at: Date) -> Reading? {
        guard let premium = (root?["quota_snapshots"] as? JSON)?["premium_interactions"] as? JSON else { return nil }
        var window = Window(label: "每月", used: nil, resetsAt: isoDate(root?["quota_reset_date_utc"]))
        if premium["unlimited"] as? Bool == true {
            window.note = "不限量" + (number(premium["credits_used"]).map { " · 已用 \(Int($0)) credits" } ?? "")
        } else if let left = number(premium["percent_remaining"]) {
            window.used = 100 - left
        } else { return nil }
        return Reading(windows: [window], at: at, plan: (root?["copilot_plan"] as? String)?.capitalized)
    }
}
