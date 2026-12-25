import AppKit

/// Run the official sign-in command in Terminal with a separate account directory.
enum AccountSetup {
    static func explanation(_ provider: Provider) -> String {
        switch provider {
        case .claude, .codex, .antigravity: L("Opens the official sign-in in Terminal. The new account is kept in its own folder, so your current sign-in isn't affected.", "会在终端里打开官方登录。新账户保存在单独的目录，不影响你现在的登录。")
        case .copilot: L("Signs in to another GitHub account with gh, then switches back to the one you use now.", "会用 gh 登录另一个 GitHub 账户，完成后切换回现在使用的账户。")
        case .cursor: L("Cursor allows one sign-in at a time. QuotaKite saves the current one to your keychain, then signs in to the new account. The Cursor CLI will use the new account, and both will be shown.", "Cursor 只能同时登录一个账户。会先把当前登录保存到钥匙串，再登录新账户；之后 Cursor CLI 使用新账户，两个都会显示。")
        default: ""
        }
    }

    static func quote(_ text: String) -> String { "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'" }

    /// 登录脚本的内容；`home` 是新账户的目录
    static func script(_ provider: Provider, tool: String, home: String) -> String {
        let command = quote(tool), folder = quote(home)
        switch provider {
        case .claude: return "CLAUDE_CONFIG_DIR=\(folder) \(command) auth login"
        case .codex: return "CODEX_HOME=\(folder) \(command) login"
        case .antigravity: return "HOME=\(folder) AGY_CLI_FORCE_FILE_TOKEN_STORAGE=true AGY_CLI_DISABLE_AUTO_UPDATE=true \(command) login"
        case .cursor: return "\(command) login"
        case .copilot:
            return """
            old=$(\(command) api user --jq .login 2>/dev/null)
            protocol=$(\(command) config get git_protocol --host github.com 2>/dev/null)
            \(command) auth login --hostname github.com --git-protocol "${protocol:-https}" --skip-ssh-key --web
            [ -n "$old" ] && \(command) auth switch --hostname github.com --user "$old"
            """
        default: return ""
        }
    }

    /// 返回错误说明；nil 表示终端已打开
    @discardableResult
    static func login(_ provider: Provider) -> String? {
        let name = [.antigravity: "agy", .copilot: "gh", .cursor: "cursor-agent"][provider] ?? provider.rawValue
        guard let tool = Tool.find(name) else { return L("The \(name) command wasn't found. Install it first.", "没有找到 \(name) 命令，请先安装。") }
        let fm = FileManager.default, home = Paths.accounts(provider) + "/" + UUID().uuidString.prefix(8).lowercased()
        let file = Paths.support + "/login.command"
        do {
            if ![.copilot, .cursor].contains(provider) { try fm.createDirectory(atPath: home, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]) }
            else { try fm.createDirectory(atPath: Paths.support, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]) }
            let text = "#!/bin/zsh\nclear\n\(script(provider, tool: tool, home: home))\necho\necho '\(L("You can close this window when you are done.", "完成后可以关闭这个窗口。"))'\n"
            try text.write(toFile: file, atomically: true, encoding: .utf8)
            try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: file)
        } catch { return error.localizedDescription }
        return NSWorkspace.shared.open(URL(fileURLWithPath: file)) ? nil : L("Couldn't open Terminal.", "无法打开终端。")
    }

    /// Only move sign-ins created by QuotaKite to the Trash.
    static func remove(_ account: Account) {
        if let home = account.home, home.hasPrefix(Paths.accounts(account.provider) + "/") {
            if account.provider == .claude, let claude = Tool.find("claude") {
                _ = Tool.run(claude, ["auth", "logout"], env: ["CLAUDE_CONFIG_DIR": home], timeout: 15)   // Claude 的登录在钥匙串里
            }
            try? FileManager.default.trashItem(at: URL(fileURLWithPath: home), resultingItemURL: nil)
        } else if account.provider == .cursor, !account.isCurrent {
            CursorSource.deleteSaved(account.id)
        }
    }
}

/// 没有自动检测到时，用户可以怎么添加
extension Provider {
    /// 可以填 API 密钥的服务，以及密钥对应的官方域名。没有列出的只能通过官方工具登录
    var keyHosts: [(name: String, host: String?)] {
        switch self {
        case .kimi: [("Kimi Code", nil)]
        case .glm: [("GLM · Z.ai", "api.z.ai"), ("GLM · " + L("Zhipu", "智谱"), "open.bigmodel.cn")]
        case .openCodeGo: [("OpenCode Go", nil)]
        default: []
        }
    }
    var website: String {
        switch self {
        case .claude: "https://claude.com/claude-code"
        case .codex: "https://openai.com/codex"
        case .cursor, .grok: "https://grok.com"
        case .antigravity: "https://antigravity.google"
        case .copilot: "https://cli.github.com"
        case .windsurf: "https://windsurf.com"
        case .kiro: "https://kiro.dev"
        case .amp: "https://ampcode.com"
        case .kimi: "https://www.kimi.com/code"
        case .workBuddy: "https://www.workbuddy.cn"
        case .glm: "https://z.ai"
        case .openCodeGo: "https://opencode.ai"
        }
    }
}
