namespace QuotaKite;

/// 一家服务的数据来源。各方法都在后台线程调用。
public abstract class Source
{
    /// 需要监听的目录
    public virtual IEnumerable<string> Watched => [];
    /// 收到本地变化时，查询当前账户的最短间隔；null 表示变化本身已带来数据，不必查询
    public virtual TimeSpan? EventGap => null;
    /// 当前账户的数据超过这个时间就查询
    public abstract TimeSpan MaxAge { get; }
    /// 查询时 CLI 自己也会写入被监听的目录
    public virtual bool WritesWhenQueried => false;

    public abstract IEnumerable<Account> Discover(Settings settings);
    /// 读取本地已有的数据，不联网。changed 是刚变化的文件；null 表示完整检查一遍
    public virtual Reading? Local(Account account, Settings settings, IReadOnlySet<string>? changed) => null;
    public abstract FetchResult Remote(Account account);

    protected static Account Default(Provider provider, string id = "default") => new(provider, id, L("Default account", "默认账户"), null, true);
    /// 默认位置排在最前，之后是用户添加的目录
    protected static IEnumerable<string?> Homes(Provider provider) => new string?[] { null }.Concat(Settings.AddedHomes(provider));

    public static readonly IReadOnlyDictionary<Provider, Source> All = new Dictionary<Provider, Source>
    {
        [Provider.Claude] = new ClaudeSource(), [Provider.Codex] = new CodexSource(), [Provider.Cursor] = new CursorSource(),
        [Provider.Antigravity] = new AntigravitySource(), [Provider.Copilot] = new CopilotSource(), [Provider.Windsurf] = new WindsurfSource(),
        [Provider.Kiro] = new KiroSource(), [Provider.Amp] = new AmpSource(), [Provider.Grok] = new GrokSource(), [Provider.Kimi] = new KimiSource(), [Provider.WorkBuddy] = new WorkBuddySource(),
        [Provider.GLM] = new GLMSource(), [Provider.OpenCodeGo] = new OpenCodeGoSource(),
    };
}
