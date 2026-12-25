import Foundation

/// 随 App 附带的 Claude Code 插件，由官方命令安装和卸载
enum ClaudePlugin {
    static var isInstalled: Bool {
        let file = json(FileManager.default.contents(atPath: Paths.home + "/.claude/plugins/installed_plugins.json"))
        return (file?["plugins"] as? JSON)?["quotabar@quotabar"] != nil
    }

    static func install() -> String? {
        guard let folder = Bundle.main.resourceURL?.appendingPathComponent("claude-plugin").path, FileManager.default.fileExists(atPath: folder) else {
            return L("Use the packaged QuotaBar.app.", "请使用打包后的 QuotaBar.app。")
        }
        return run(["plugin", "install", "quotabar", "--marketplace", folder, "--scope", "user"])
    }

    static func uninstall() -> String? {
        run(["plugin", "uninstall", "quotabar@quotabar"]) ?? run(["plugin", "marketplace", "remove", "quotabar"])
    }

    private static func run(_ arguments: [String]) -> String? {
        guard let claude = Tool.find("claude") else { return L("The claude command wasn't found.", "没有找到 claude 命令。") }
        guard let result = Tool.run(claude, arguments, timeout: 60) else { return L("Couldn't run claude.", "无法运行 claude。") }
        return result.status == 0 ? nil : String(data: result.output.suffix(400), encoding: .utf8) ?? L("claude returned error \(result.status).", "claude 返回错误 \(result.status)。")
    }
}
