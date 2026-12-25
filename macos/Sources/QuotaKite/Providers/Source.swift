import Foundation

/// 一家服务的数据来源。各方法都在后台队列调用。
protocol Source {
    /// 需要监听的目录
    var watched: [String] { get }
    /// 收到本地变化时，查询当前账户的最短间隔；nil 表示变化本身已带来数据，不必查询
    var eventGap: TimeInterval? { get }
    /// 当前账户的数据超过这个时间就查询
    var maxAge: TimeInterval { get }
    /// 查询时 CLI 自己也会写入被监听的目录
    var writesWhenQueried: Bool { get }

    func discover(_ settings: Settings) -> [Account]
    /// 读取本地已有的数据，不联网。`changed` 是刚变化的文件；nil 表示完整检查一遍
    func local(_ account: Account, _ settings: Settings, changed: Set<String>?) -> Reading?
    func remote(_ account: Account) -> FetchResult
}

extension Source {
    var watched: [String] { [] }
    var eventGap: TimeInterval? { nil }
    var writesWhenQueried: Bool { false }
    func local(_ account: Account, _ settings: Settings, changed: Set<String>?) -> Reading? { nil }
}

/// 同一账户登录在多处时只留第一处；默认位置排在最前
func unique(_ accounts: [Account]) -> [Account] {
    var seen = Set<String>()
    return accounts.filter { seen.insert($0.key).inserted }
}

let sources: [Provider: Source] = [
    .claude: ClaudeSource(), .codex: CodexSource(), .cursor: CursorSource(),
    .antigravity: AntigravitySource(), .copilot: CopilotSource(),
    .windsurf: WindsurfSource(), .kiro: KiroSource(), .amp: AmpSource(), .grok: GrokSource(),
    .kimi: KimiSource(), .workBuddy: WorkBuddySource(), .glm: GLMSource(), .openCodeGo: OpenCodeGoSource(),
]
