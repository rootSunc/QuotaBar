import Foundation

/// Use the official CLI to manage the bundled Claude Code plugin.
enum ClaudePlugin {
    static var isInstalled: Bool {
        let file = json(FileManager.default.contents(atPath: Paths.home + "/.claude/plugins/installed_plugins.json"))
        return (file?["plugins"] as? JSON)?["quotakite@quotakite"] != nil
    }

    static func install() -> String? {
        guard let folder = Bundle.main.resourceURL?.appendingPathComponent("claude-plugin").path, FileManager.default.fileExists(atPath: folder) else {
            return L("Use the packaged QuotaKite.app.", "请使用打包后的 QuotaKite.app。")
        }
        return run(["plugin", "install", "quotakite", "--marketplace", folder, "--scope", "user"])
    }

    static func uninstall() -> String? {
        run(["plugin", "uninstall", "quotakite@quotakite"]) ?? run(["plugin", "marketplace", "remove", "quotakite"])
    }

    private static func run(_ arguments: [String]) -> String? {
        guard let claude = Tool.find("claude") else { return L("The claude command wasn't found.", "没有找到 claude 命令。") }
        guard let result = Tool.run(claude, arguments, timeout: 60) else { return L("Couldn't run claude.", "无法运行 claude。") }
        return result.status == 0 ? nil : String(data: result.output.suffix(400), encoding: .utf8) ?? L("claude returned error \(result.status).", "claude 返回错误 \(result.status)。")
    }
}
