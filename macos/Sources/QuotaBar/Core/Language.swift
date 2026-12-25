import Foundation

enum Language: String, CaseIterable, Codable {
    case en, zh

    var name: String { self == .en ? "English" : "简体中文" }
    /// 当前界面语言。默认英文，由设置决定
    static var current: Language = Settings.load().language ?? .en
}

/// 按当前语言取文案
func L(_ english: String, _ chinese: String) -> String { Language.current == .en ? english : chinese }

/// 查询失败的原因。保存原因而不是文字，切换语言后能立即换过来
enum Failure: Equatable {
    case missingTool(String), signedOut, queryFailed, timeout, badFormat, offline, limited, tooFrequent, noCopilot, noPlan, tokensOnly, renew(String), status(Int)

    var text: String {
        switch self {
        case .missingTool(let name): L("\(name) command not found", "未找到 \(name) 命令")
        case .signedOut: L("Signed out, please sign in again", "登录已失效，请重新登录")
        case .queryFailed: L("Check failed, you may need to sign in again", "查询失败，可能需要重新登录")
        case .timeout: L("Check timed out", "查询超时")
        case .badFormat: L("Unexpected response format", "返回格式有变化")
        case .offline: L("offline", "网络不可用")
        case .limited: L("Usage endpoint is rate limited", "额度接口限流中")
        case .tooFrequent: L("Too many checks", "查询过于频繁")
        case .noCopilot: L("No Copilot on this account", "该账户没有 Copilot")
        case .noPlan: L("No quota plan on this account", "该账户没有额度套餐")
        case .tokensOnly: L("Quota not available yet, token usage only", "暂不支持额度，只有 Token 用量")
        case .renew(let name): L("Open \(name) to update", "打开 \(name) 后更新")
        case .status(let code): L("Server returned \(code)", "服务返回 \(code)")
        }
    }
}
