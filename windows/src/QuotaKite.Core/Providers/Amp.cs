using System.Globalization;
using System.Text.RegularExpressions;

namespace QuotaKite;

/// 通过官方 `amp usage` 查询，它输出给人看的文字
public sealed class AmpSource : Source
{
    public override TimeSpan MaxAge => TimeSpan.FromMinutes(30);

    public override IEnumerable<Account> Discover(Settings settings) =>
        Tool.Find("amp") != null && File.Exists(Paths.InHome(".local", "share", "amp", "secrets.json")) ? [Default(Provider.Amp)] : [];

    public override FetchResult Remote(Account account)
    {
        if (Tool.Find("amp") is not { } amp) return Failure.MissingTool("amp");
        var result = Tool.Run(amp, ["usage"], TimeSpan.FromSeconds(30), new() { ["NO_COLOR"] = "1" });
        if (result?.Status != 0) return Failure.QueryFailed;
        if (ParseUsage(result.Text, DateTimeOffset.UtcNow) is { } reading) return FetchResult.Of(reading);
        // 只有余额、没有额度的账户不算格式变化
        return result.Text.Contains("Signed in") ? new FetchResult(null, Failure.NoPlan, TimeSpan.FromHours(6)) : Failure.BadFormat;
    }

    public static Reading? ParseUsage(string output, DateTimeOffset at)
    {
        var text = Regex.Replace(output, "\u001b\\[[0-9;]*m", "").Replace("**", "");
        static double? Number(Group group) => double.TryParse(group.Value.Replace(",", ""), NumberStyles.Float, CultureInfo.InvariantCulture, out var value) ? value : null;
        static double? Used(Group left, Group total) => Number(left) is { } l && Number(total) is > 0 and var t ? Math.Clamp((1 - l / t) * 100, 0, 100) : null;
        var windows = new List<Window>();
        string? plan = null;
        if (Regex.Match(text, @"Amp ([^\n:]+) Tier: agent usage \$([\d.,]+) of \$([\d.,]+) remaining") is { Success: true } tier)
        {
            plan = tier.Groups[1].Value;
            var period = Regex.Match(text, @"period \d{4}-\d\d-\d\d to (\d{4}-\d\d-\d\d)");
            var reset = period.Success ? IsoDate(period.Groups[1].Value + "T00:00:00Z") : null;
            if (Used(tier.Groups[2], tier.Groups[3]) is { } agent) windows.Add(new(Kind.Monthly, agent, reset));
            if (Regex.Match(text, @"orb usage ([\d.,]+)h of ([\d.,]+)h") is { Success: true } orb && Used(orb.Groups[1], orb.Groups[2]) is { } hours) windows.Add(new(Kind.Monthly, hours, reset, "Orb"));
        }
        if (Regex.Match(text, @"Amp Free: \$([\d.,]+) ?/ ?\$([\d.,]+) remaining") is { Success: true } free && Used(free.Groups[1], free.Groups[2]) is { } share) windows.Add(new(Kind.Daily, share, Group: "Free"));
        else if (Regex.Match(text, @"Amp Free: ([\d.]+)% remaining") is { Success: true } percent && Number(percent.Groups[1]) is { } left) windows.Add(new(Kind.Daily, 100 - left, Group: "Free"));
        return Reading.From(windows, at, plan);
    }
}
