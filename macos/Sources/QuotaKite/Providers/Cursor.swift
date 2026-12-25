import Foundation

/// Cursor CLI has one active sign-in. Keep additional accounts in separate Keychain entries.
final class CursorSource: Source {
    static let service = Paths.storageName + "-cursor"

    var watched: [String] { [Paths.home + "/.cursor"] }
    var eventGap: TimeInterval? { 60 }
    var maxAge: TimeInterval { 900 }

    private let lock = NSLock()
    private var tokens: [String: String] = [:]   // In memory only

    static func subject(_ token: String) -> String? { jwtClaims(token)?["sub"] as? String }

    static func currentToken() -> String? { read("cursor-access-token", nil) }

    private static func read(_ service: String, _ account: String?) -> String? {
        let result = Tool.run("/usr/bin/security", ["find-generic-password", "-s", service] + (account.map { ["-a", $0] } ?? []) + ["-w"], timeout: 60)
        guard let result, result.status == 0 else { return nil }
        return String(data: result.output, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func currentEmail() -> String? {
        (json(FileManager.default.contents(atPath: Paths.home + "/.cursor/cli-config.json"))?["authInfo"] as? JSON)?["email"] as? String
    }

    /// 保存当前登录，返回账户；命令经标准输入传给 security，token 不出现在进程参数里
    static func saveCurrent() -> Settings.Saved? {
        guard let token = currentToken(), let id = subject(token), !(id + token).contains(where: { "\"\\\n".contains($0) }) else { return nil }
        let command = "add-generic-password -U -s \(service) -a \"\(id)\" -w \"\(token)\"\n"
        guard Tool.run("/usr/bin/security", ["-i"], input: command, timeout: 60)?.status == 0, read(service, id) == token else { return nil }
        return Settings.Saved(id: id, label: currentEmail() ?? "")
    }

    static func deleteSaved(_ id: String) {
        _ = Tool.run("/usr/bin/security", ["delete-generic-password", "-s", service, "-a", id], timeout: 60)
    }

    func discover(_ settings: Settings) -> [Account] {
        var found: [Account] = [], fresh: [String: String] = [:]
        if let token = Self.currentToken(), let id = Self.subject(token) {
            fresh[id] = token
            found.append(Account(provider: .cursor, id: id, label: Self.currentEmail() ?? "", home: nil, isCurrent: true))
        }
        for saved in settings.cursor where fresh[saved.id] == nil {
            fresh[saved.id] = lock.withLock { tokens[saved.id] } ?? Self.read(Self.service, saved.id)
            found.append(Account(provider: .cursor, id: saved.id, label: saved.label, home: nil, isCurrent: false))
        }
        lock.withLock { tokens = fresh }
        return found
    }

    func remote(_ account: Account) -> FetchResult {
        guard let token = lock.withLock({ tokens[account.id] }),
              let user = account.id.addingPercentEncoding(withAllowedCharacters: .alphanumerics) else { return .failed(.signedOut) }
        let headers = ["Cookie": "WorkosCursorSessionToken=\(user)%3A%3A\(token)", "Origin": "https://cursor.com", "Content-Type": "application/json"]
        let period = HTTP.send("https://cursor.com/api/dashboard/get-current-period-usage", method: "POST", headers: headers, body: Data("{}".utf8))
        guard period.status == 200 else { return HTTP.failure(period) }
        let summary = HTTP.send("https://cursor.com/api/usage-summary", headers: headers)
        guard summary.status == 200 else { return HTTP.failure(summary) }
        guard let reading = Self.parse(period: json(period.body), summary: json(summary.body), at: Date()) else { return .failed(.badFormat) }
        return .ok(reading)
    }

    /// Daily token usage of the current account since `since`; nil when signed out or the query fails
    static func usage(since: Date) -> [String: Tokens]? {
        guard let token = currentToken(), let user = subject(token)?.addingPercentEncoding(withAllowedCharacters: .alphanumerics) else { return nil }
        let headers = ["Cookie": "WorkosCursorSessionToken=\(user)%3A%3A\(token)", "Origin": "https://cursor.com", "Content-Type": "application/json"]
        var days: [String: Tokens] = [:], read = 0
        for page in 1...50 {   // 1000 events per page; the limit is only a safeguard
            let body = #"{"teamId":0,"startDate":"\#(Int(since.timeIntervalSince1970 * 1000))","endDate":"\#(Int(Date().timeIntervalSince1970 * 1000))","page":\#(page),"pageSize":1000}"#
            let more: Bool? = autoreleasepool {
                let response = HTTP.send("https://cursor.com/api/dashboard/get-filtered-usage-events", method: "POST", headers: headers, body: Data(body.utf8))
                guard response.status == 200, let root = json(response.body) else { return nil }
                let count = add(root, to: &days)
                read += count
                return count > 0 && read < Int(number(root["totalUsageEventsCount"]) ?? 0)
            }
            guard let more else { return nil }
            if !more { break }
        }
        return days
    }

    /// Adds one page of events to the daily usage and returns the number of events
    static func add(_ root: JSON, to days: inout [String: Tokens]) -> Int {
        let events = root["usageEventsDisplay"] as? [JSON] ?? []
        for event in events {
            guard let time = number(event["timestamp"]), let usage = event["tokenUsage"] as? JSON else { continue }
            func count(_ name: String) -> Int { max(0, Int(number(usage[name]) ?? 0)) }
            days[TokenStats.day(Date(timeIntervalSince1970: time / 1000)), default: Tokens()] = (days[TokenStats.day(Date(timeIntervalSince1970: time / 1000))] ?? Tokens())
                + Tokens(new: count("inputTokens") + count("cacheWriteTokens") + count("outputTokens"), cached: count("cacheReadTokens"))
        }
        return events.count
    }

    /// 两个接口是两份不同的额度：前者是当前计费周期（现为每周），后者是每月
    static func parse(period: JSON?, summary: JSON?, at: Date) -> Reading? {
        var windows: [Window] = []
        if let start = number(period?["billingCycleStart"]), let end = number(period?["billingCycleEnd"]),
           let used = number((period?["planUsage"] as? JSON)?["totalPercentUsed"]) {
            windows.append(Window(kind: windowKind(seconds: (end - start) / 1000), used: used, resetsAt: Date(timeIntervalSince1970: end / 1000)))
        }
        if let used = number(((summary?["individualUsage"] as? JSON)?["plan"] as? JSON)?["totalPercentUsed"]) {
            let monthly = Window(kind: .monthly, used: used, resetsAt: isoDate(summary?["billingCycleEnd"]))
            if windows.first?.label != monthly.label { windows.append(monthly) }
        }
        return windows.isEmpty ? nil : Reading(windows: windows, at: at, plan: (summary?["membershipType"] as? String)?.capitalized)
    }
}
