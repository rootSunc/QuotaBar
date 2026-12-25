namespace QuotaKite;

public enum Language { En, Zh }

public static class Text
{
    /// 当前界面语言。默认英文，由设置决定
    public static Language Current { get; set; } = Language.En;
    public static string Name(Language language) => language == Language.En ? "English" : "简体中文";
    /// 按当前语言取文案
    public static string L(string english, string chinese) => Current == Language.En ? english : chinese;
}

/// 查询失败的原因。保存原因而不是文字，切换语言后能立即换过来
public sealed record Failure(Func<string> Message, string Id)
{
    public string Text => Message();
    public bool Equals(Failure? other) => other?.Id == Id;
    public override int GetHashCode() => Id.GetHashCode();

    private static Failure Make(string id, string english, string chinese) => new(() => L(english, chinese), id);
    public static Failure MissingTool(string name) => Make("missing:" + name, $"{name} command not found", $"未找到 {name} 命令");
    public static Failure Renew(string name) => Make("renew:" + name, $"Open {name} to update", $"打开 {name} 后更新");
    public static Failure Status(int code) => Make("status:" + code, $"Server returned {code}", $"服务返回 {code}");
    public static readonly Failure SignedOut = Make("signedOut", "Signed out, please sign in again", "登录已失效，请重新登录");
    public static readonly Failure QueryFailed = Make("queryFailed", "Check failed, you may need to sign in again", "查询失败，可能需要重新登录");
    public static readonly Failure Timeout = Make("timeout", "Check timed out", "查询超时");
    public static readonly Failure BadFormat = Make("badFormat", "Unexpected response format", "返回格式有变化");
    public static readonly Failure Offline = Make("offline", "offline", "网络不可用");
    public static readonly Failure Limited = Make("limited", "Usage endpoint is rate limited", "额度接口限流中");
    public static readonly Failure TooFrequent = Make("tooFrequent", "Too many checks", "查询过于频繁");
    public static readonly Failure NoCopilot = Make("noCopilot", "No Copilot on this account", "该账户没有 Copilot");
    public static readonly Failure NoPlan = Make("noPlan", "No quota plan on this account", "该账户没有额度套餐");
    public static readonly Failure TokensOnly = Make("tokensOnly", "Quota not available yet, token usage only", "暂不支持额度，只有 Token 用量");
}
