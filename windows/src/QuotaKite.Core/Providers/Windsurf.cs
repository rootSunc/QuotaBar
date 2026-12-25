namespace QuotaKite;

/// Windsurf（新版改名为 Devin）把额度缓存在本机数据库里。只读这份缓存，不联网，所以要打开 Windsurf 才会更新。
public sealed class WindsurfSource : Source
{
    public override TimeSpan MaxAge => TimeSpan.FromDays(1);

    private static Reading? Cached()
    {
        return new[] { "Devin", "Windsurf" }.Select(app =>
        {
            var database = Path.Combine(Paths.Roaming, app, "User", "globalStorage", "state.vscdb");
            return new[] { database, database + "-wal" }.Max(Files.Modified) is { } modified
                ? ParsePlan(Parse(SQLite.First(database, "SELECT value FROM ItemTable WHERE key = 'windsurf.settings.cachedPlanInfo'")), modified) : null;
        }).MaxBy(reading => reading?.At);
    }

    public override IEnumerable<Account> Discover(Settings settings) => Cached() == null ? [] : [Default(Provider.Windsurf)];
    public override Reading? Local(Account account, Settings settings, IReadOnlySet<string>? changed) => Cached();
    public override FetchResult Remote(Account account) => Cached() is { } reading && DateTimeOffset.UtcNow - reading.At < MaxAge ? FetchResult.Of(reading) : Failure.Renew("Windsurf");

    /// 新套餐给每天和每周的剩余比例；旧套餐只有每月的次数
    public static Reading? ParsePlan(JsonObject? root, DateTimeOffset at)
    {
        JsonObject? quota = Obj(root?["quotaUsage"]), usage = Obj(root?["usage"]);
        var windows = new[] { ("daily", Kind.Daily), ("weekly", Kind.Weekly) }.Select(x =>
            Num(quota?[x.Item1 + "RemainingPercent"]) is { } left ? new Window(x.Item2, 100 - left, EpochDate(Num(quota![x.Item1 + "ResetAtUnix"]))) : null).OfType<Window>().ToList();
        if (windows.Count == 0)
        {
            var end = EpochDate(Num(root?["endTimestamp"]) / 1000);
            foreach (var (name, suffix, group) in new[] { ("messages", "Messages", "Chat"), ("flowActions", "FlowActions", "Flow") })
            {
                if (Num(usage?[name]) is > 0 and var total && (Num(usage!["used" + suffix]) ?? total - Num(usage["remaining" + suffix])) is { } used)
                    windows.Add(new(Kind.Monthly, Math.Clamp(used / total * 100, 0, 100), end, group));
            }
        }
        return Reading.From(windows, at, Str(root?["planName"]));
    }
}
