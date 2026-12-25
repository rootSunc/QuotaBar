import Foundation

/// 通过官方 `amp usage` 查询，它输出给人看的文字
struct AmpSource: Source {
    var maxAge: TimeInterval { 1800 }

    func discover(_ settings: Settings) -> [Account] {
        guard Tool.find("amp") != nil, FileManager.default.fileExists(atPath: Paths.home + "/.local/share/amp/secrets.json") else { return [] }
        return [Account(provider: .amp, id: "default", label: L("Default account", "默认账户"), home: nil, isCurrent: true)]
    }

    func remote(_ account: Account) -> FetchResult {
        guard let amp = Tool.find("amp") else { return .failed(.missingTool("amp")) }
        guard let result = Tool.run(amp, ["usage"], env: ["NO_COLOR": "1"], timeout: 30), result.status == 0, let text = String(data: result.output, encoding: .utf8) else { return .failed(.queryFailed) }
        if let reading = Self.parse(text, at: Date()) { return .ok(reading) }
        // 只有余额、没有额度的账户不算格式变化
        return .failed(text.contains("Signed in") ? .noPlan : .badFormat, retryAfter: text.contains("Signed in") ? 6 * 3600 : nil)
    }

    static func parse(_ output: String, at: Date) -> Reading? {
        let text = output.replacingOccurrences(of: "\u{1B}\\[[0-9;]*m", with: "", options: .regularExpression).replacingOccurrences(of: "**", with: "")
        func match(_ pattern: String) -> [String]? {
            guard let regex = try? NSRegularExpression(pattern: pattern), let found = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
            return (1..<found.numberOfRanges).map { Range(found.range(at: $0), in: text).map { String(text[$0]) } ?? "" }
        }
        func used(_ left: String, _ total: String) -> Double? {
            guard let left = Double(left.replacingOccurrences(of: ",", with: "")), let total = Double(total.replacingOccurrences(of: ",", with: "")), total > 0 else { return nil }
            return min(100, max(0, (1 - left / total) * 100))
        }
        var windows: [Window] = [], plan: String?
        if let tier = match(#"Amp ([^\n:]+) Tier: agent usage \$([\d.,]+) of \$([\d.,]+) remaining"#) {
            plan = tier[0]
            let reset = match(#"period \d{4}-\d\d-\d\d to (\d{4}-\d\d-\d\d)"#).flatMap { isoDate($0[0] + "T00:00:00Z") }
            if let agent = used(tier[1], tier[2]) { windows.append(Window(kind: .monthly, used: agent, resetsAt: reset)) }
            if let orb = match(#"orb usage ([\d.,]+)h of ([\d.,]+)h"#), let hours = used(orb[0], orb[1]) { windows.append(Window(kind: .monthly, group: "Orb", used: hours, resetsAt: reset)) }
        }
        if let free = match(#"Amp Free: \$([\d.,]+) ?/ ?\$([\d.,]+) remaining"#), let share = used(free[0], free[1]) {
            windows.append(Window(kind: .daily, group: "Free", used: share))
        } else if let free = match(#"Amp Free: ([\d.]+)% remaining"#), let left = Double(free[0]) {
            windows.append(Window(kind: .daily, group: "Free", used: 100 - left))
        }
        return windows.isEmpty ? nil : Reading(windows: windows, at: at, plan: plan)
    }
}
