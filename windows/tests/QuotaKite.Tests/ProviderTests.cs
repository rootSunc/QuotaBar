using System.Text;
using static QuotaKite.Json;

// 语言和路径是全局设置，测试不并行
[assembly: CollectionBehavior(DisableTestParallelization = true)]

namespace QuotaKite.Tests;

/// 前五家的样本取自真实响应的结构，账户信息均已替换；其余按公开资料编写，没有用真实账户核对过
public class ProviderTests
{
    private static readonly DateTimeOffset Now = DateTimeOffset.FromUnixTimeSeconds(1_798_000_000);
    private static DateTimeOffset At(string text) => IsoDate(text)!.Value;
    private static void Used(Reading? reading, params double?[] expected) => Assert.Equal(expected, reading!.Windows.Select(w => w.Used is { } used ? Math.Round(used, 3) : (double?)null));
    private static void Kinds(Reading? reading, params Kind[] expected) => Assert.Equal(expected, reading!.Windows.Select(w => w.Kind));

    [Fact]
    public void Claude()
    {
        var live = ClaudeSource.ParseLive("""{"windows":[{"kind":"five_hour","percentUsed":12.5,"resetsAt":"2026-12-24T22:50:00.000Z"},{"kind":"seven_day","percentUsed":69},{"kind":"spend_limit","percentUsed":99}]}"""u8.ToArray(), Now);
        Used(live, 12.5, 69);
        Kinds(live, Kind.FiveHour, Kind.Weekly);
        Assert.Equal(DateTimeOffset.FromUnixTimeSeconds(1_798_152_600), live!.Windows[0].ResetsAt);
        Assert.Null(ClaudeSource.ParseLive("{\"windo"u8.ToArray(), Now));   // 写了一半的文件不能当作数据

        var config = Parse("""{"oauthAccount":{"organizationType":"claude_team"},"cachedUsageUtilization":{"fetchedAtMs":1798000000000,"accountUuid":"user-1","utilization":{"five_hour":{"utilization":10,"resets_at":"2026-12-24T17:30:00.123456+00:00"},"seven_day":{"utilization":59,"resets_at":null},"seven_day_opus":null}}}""");
        var cached = ClaudeSource.ParseCache(config, "user-1_org-1");
        Used(cached, 10, 59);
        Assert.Equal(("Team", Now), (cached!.Plan, cached.At));
        Assert.Null(ClaudeSource.ParseCache(config, "user-2_org-1"));   // 换账户后不能沿用旧账户的缓存
    }

    [Fact]
    public void CodeBuddy()
    {
        var reading = WorkBuddySource.ParseUsage(Parse("""{"code":0,"data":{"SubscriptionPackageName":"体验版","Packages":[{"CycleTotalCapacity":"500","CycleRemainCapacity":"450","CycleUsedCapacity":"50"},{"CycleTotalCapacity":"500","CycleRemainCapacity":"300"}]}}"""), Now);
        Used(reading, 25);
        Assert.Equal("体验版", reading!.Plan);
        Assert.Null(WorkBuddySource.ParseUsage(Parse("""{"code":0,"data":{"Packages":[]}}"""), Now));   // 没有资源包时用量未知
        Assert.Null(WorkBuddySource.User(Parse("""{"account":{"uid":""}}""")));
    }

    [Fact]
    public void CodexLog()
    {
        static string Line(string time, string id, int used) => $$$$"""{"timestamp":"{{{{time}}}}","payload":{"type":"token_count","rate_limits":{"limit_id":"{{{{id}}}}","primary":{"used_percent":{{{{used}}}},"window_minutes":10080,"resets_at":1798483887},"secondary":null,"plan_type":"pro"}}}""";
        var log = string.Join('\n', "half a line", Line("2026-12-24T10:00:00.1Z", "codex", 80), Line("2026-12-24T11:00:00.1Z", "codex", 85), Line("2026-12-24T12:00:00.1Z", "other_model", 3), "{\"timestamp\":\"x\"}");
        var reading = CodexSource.LastReading(log);
        Used(reading, 85);
        Kinds(reading, Kind.Weekly);
        Assert.Equal(At("2026-12-24T11:00:00Z"), reading!.At);
        Assert.Null(CodexSource.LastReading("没有额度"));
        Assert.Null(CodexSource.LastReading(""));

        var server = CodexSource.ParseLimits(Parse("""{"primary":{"usedPercent":40,"windowDurationMins":300,"resetsAt":1798483887},"secondary":{"usedPercent":85,"windowDurationMins":10080},"planType":"pro"}"""), Now);
        Used(server, 40, 85);
        Kinds(server, Kind.FiveHour, Kind.Weekly);
        Assert.Equal("Pro", server!.Plan);
    }

    [Fact]
    public void Cursor()
    {
        var period = Parse("""{"billingCycleStart":"1797800000000","billingCycleEnd":"1798404800000","planUsage":{"totalPercentUsed":70.4}}""");
        var summary = Parse("""{"membershipType":"pro","billingCycleEnd":"2027-01-10T00:00:00.000Z","individualUsage":{"plan":{"totalPercentUsed":0}}}""");
        var reading = CursorSource.ParseUsage(period, summary, Now);
        Used(reading, 70.4, 0);
        Kinds(reading, Kind.Weekly, Kind.Monthly);
        Assert.Null(CursorSource.ParseUsage(Parse("{}"), null, Now));
    }

    [Fact]
    public void Antigravity()
    {
        var reading = AntigravitySource.ParseUsage(Parse("""{"command":{"data":{"groups":[{"name":"Gemini Models","buckets":[{"window":"5h","remaining_fraction":1,"reset_time":"2026-12-24T22:00:00Z"},{"window":"weekly","remaining_fraction":0.13}]},{"name":"Claude and GPT models","buckets":[{"window":"5h","remaining_fraction":0}]}]}}}"""), Now);
        Used(reading, 0, 87, 100);
        Assert.Equal(["Gemini", "Gemini", "Claude/GPT"], reading!.Windows.Select(w => w.Group));
    }

    [Fact]
    public void Copilot()
    {
        var free = CopilotSource.ParseUsage(Parse("""{"copilot_plan":"business","quota_reset_date_utc":"2027-01-01T00:00:00.000Z","quota_snapshots":{"premium_interactions":{"unlimited":true,"percent_remaining":100,"credits_used":50}}}"""), Now);
        Assert.Equal((null, 50d), (free!.Windows[0].Used, free.Windows[0].Credits));
        Used(CopilotSource.ParseUsage(Parse("""{"quota_snapshots":{"premium_interactions":{"unlimited":false,"percent_remaining":25.5}}}"""), Now), 74.5);

        var two = CopilotSource.ParseHosts("ghe.corp.com:\r\n    users:\r\n        nope:\r\n    user: nope\r\ngithub.com:\r\n    git_protocol: ssh\r\n    users:\r\n        alice:\r\n            oauth_token: x\r\n        bob:\r\n    user: bob\r\n");
        Assert.Equal(["alice", "bob"], two.Users);
        Assert.Equal("bob", two.Active);
        Assert.Equal(["solo"], CopilotSource.ParseHosts("github.com:\n    oauth_token: x\n    user: solo\n").Users);
        Assert.Empty(CopilotSource.ParseHosts("").Users);
    }

    [Fact]
    public void Grok()
    {
        var billing = GrokSource.ParseBilling(Parse("""{"config":{"creditUsagePercent":42.5,"currentPeriod":{"start":"2026-12-20T00:00:00Z","end":"2026-12-27T00:00:00Z"}}}"""), Now);
        Assert.Equal([new Window(Kind.Weekly, 42.5, At("2026-12-27T00:00:00Z"))], billing!.Windows);
        Assert.Null(GrokSource.ParseBilling(Parse("""{"config":{"currentPeriod":{"start":"2026-12-20T00:00:00Z","end":"2026-12-27T00:00:00Z"}}}"""), Now));   // 没有百分比时用量未知，不能显示 0%
        Used(GrokSource.ParseCommand(Parse("""{"status":"ok","plan":"Super","period":"weekly","usedPercent":68.31,"partialFailure":null}"""), Now), 68.31);
        Assert.Null(GrokSource.ParseCommand(Parse("""{"status":"ok","usedPercent":1,"partialFailure":"stale"}"""), Now));
        Assert.Null(GrokSource.ParseCommand(Parse("""{"status":"modelEndpoint"}"""), Now));
        Assert.Equal("new", Str(GrokSource.Login(Parse("""{"https://accounts.x.ai/sign-in":{"key":"old"},"https://auth.x.ai::id":{"key":"new"}}"""))!["key"]));
    }

    [Fact]
    public void Kimi()
    {
        var ratios = KimiSource.ParseUsage(Parse("""{"usages":{"limit_5h":{"used_ratio":0.625},"limit_7d":{"used_ratio":0.125,"reset_time":"2026-12-28T00:00:00Z"},"limit_month_total":{"used_ratio":0.5}}}"""), Now);
        Used(ratios, 62.5, 12.5, 50);
        Kinds(ratios, Kind.FiveHour, Kind.Weekly, Kind.Monthly);
        Used(KimiSource.ParseUsage(Parse("""{"usage":{"limit":"100","used":"25"},"limits":[{"window":{"duration":300,"timeUnit":"TIME_UNIT_MINUTE"},"detail":{"limit":"200","remaining":"50"}}]}"""), Now), 75, 25);
        Assert.Null(KimiSource.ParseUsage(Parse("{}"), Now));
    }

    [Fact]
    public void OpenCodeAndGlm()
    {
        var go = OpenCodeGoSource.ParseUsage(Parse("""{"usage":{"rolling":{"percent":0.5,"resetsAt":"2026-12-25T05:00:00.000Z"},"monthly":{"percent":80}}}"""), Now);
        Used(go, 0.5, 80);
        Kinds(go, Kind.FiveHour, Kind.Monthly);
        Assert.Equal("k", OpenCode.Secret(Parse("""{"type":"api","key":"k"}"""), Now));
        Assert.Equal("a", OpenCode.Secret(Parse("""{"type":"oauth","access":"a","expires":1798000001000}"""), Now));
        Assert.Null(OpenCode.Secret(Parse("""{"type":"oauth","access":"a","expires":1797999999000}"""), Now));

        var glm = GLMSource.ParseUsage(Parse("""{"code":200,"success":true,"data":{"level":"lite","limits":[{"type":"TOKENS_LIMIT","unit":3,"number":5,"percentage":25,"nextResetTime":1798010000000},{"type":"CREDIT_LIMIT","unit":6,"number":1,"usage":10000,"currentValue":1050,"percentage":10},{"type":"TIME_LIMIT","unit":5,"number":1,"usage":1000,"currentValue":224,"percentage":22},{"type":"NEW","unit":1,"number":1,"percentage":1}]}}"""), Now);
        Used(glm, 25, 10.5, 22.4);
        Kinds(glm, Kind.FiveHour, Kind.Weekly, Kind.Monthly);
        Assert.Equal("Lite", glm!.Plan);

        static GLMSource.Login? Login(string url) => GLMSource.FromClaude(new() { ["env"] = new JsonObject { ["ANTHROPIC_BASE_URL"] = url, ["ANTHROPIC_AUTH_TOKEN"] = "k" } });
        Assert.Equal("api.z.ai", Login("https://api.z.ai/api/anthropic")?.Host);
        Assert.Null(Login("https://api.z.ai.example.com/api"));
        Assert.Null(Login("http://api.z.ai/api/anthropic"));
        Assert.Null(GLMSource.FromClaude(Parse("""{"env":{"ANTHROPIC_AUTH_TOKEN":"k"}}""")));   // 没改地址的是 Anthropic 的密钥
    }

    [Fact]
    public void Amp()
    {
        var reset = At("2027-01-13T00:00:00Z");
        var tier = AmpSource.ParseUsage("Signed in as me@example.com\nAmp Megawatt Tier: agent usage $15 of $20 remaining (75%), orb usage 750h of 1,500h a1.small orb hours remaining (50%) - period 2026-12-13 to 2027-01-13, resets upon renewal in 19 days\n", Now);
        Assert.Equal([new Window(Kind.Monthly, 25, reset), new Window(Kind.Monthly, 50, reset, "Orb")], tier!.Windows);
        Assert.Equal("Megawatt", tier.Plan);
        Used(AmpSource.ParseUsage("\u001b[1m**Amp Free:**\u001b[0m $6/$10 remaining (replenishes +$0.5/hour)", Now), 40);
        Used(AmpSource.ParseUsage("Amp Free: 61% remaining today (resets daily)", Now), 39);
        Assert.Null(AmpSource.ParseUsage("Signed in as me@example.com\nIndividual credits: $12 remaining", Now));
    }

    [Fact]
    public void Kiro()
    {
        static Reading? Read(string extra) => KiroSource.ParseUsage(Parse($$"""{"nextDateReset":1.7988E9,"subscriptionInfo":{"subscriptionTitle":"KIRO POWER"},"usageBreakdownList":[{"resourceType":"CREDIT","usageLimitWithPrecision":1000.0,{{extra}}}]}"""), Now);
        Used(Read("\"currentUsageWithPrecision\":250.0"), 25);
        Used(Read("\"currentUsageWithPrecision\":1300.5,\"currentOveragesWithPrecision\":300.5"), 100);   // 超额部分不算在套餐里
        Used(Read("\"currentUsageWithPrecision\":600.0,\"bonuses\":[{\"usageLimit\":500}]"), 40);
        Assert.Equal("Power", Read("\"currentUsage\":1")!.Plan);
        Assert.Equal("https://q.eu-central-1.amazonaws.com/", KiroSource.Endpoint("arn:aws:codewhisperer:eu-central-1:1:profile/x"));
        Assert.Null(KiroSource.Endpoint("arn:aws:codewhisperer:evil.com/:1:profile/x"));
        Assert.Null(KiroSource.Endpoint("nonsense"));
    }

    [Fact]
    public void Windsurf()
    {
        var quota = WindsurfSource.ParsePlan(Parse("""{"planName":"Pro","quotaUsage":{"dailyRemainingPercent":9,"weeklyRemainingPercent":54,"dailyResetAtUnix":1798080000}}"""), Now);
        Assert.Equal([new Window(Kind.Daily, 91, DateTimeOffset.FromUnixTimeSeconds(1_798_080_000)), new Window(Kind.Weekly, 46)], quota!.Windows);
        var counts = WindsurfSource.ParsePlan(Parse("""{"endTimestamp":1798500000000,"usage":{"messages":500,"usedMessages":125,"flowActions":0}}"""), Now);
        Assert.Equal([new Window(Kind.Monthly, 25, DateTimeOffset.FromUnixTimeSeconds(1_798_500_000), "Chat")], counts!.Windows);
        Assert.Null(WindsurfSource.ParsePlan(Parse("""{"planName":"Free"}"""), Now));
    }

    /// 类型和预期不符时只能读不到，不能抛异常
    [Fact]
    public void UnexpectedTypes()
    {
        foreach (var text in new[] { "[]", "1", "null", "{", "", """{"usage":[],"data":1,"config":"x","limits":{},"usages":[],"quota_snapshots":[],"command":[1],"usageBreakdownList":[1],"quotaUsage":true,"windows":"x"}""" })
        {
            var root = Parse(text);
            Assert.All(new[] { ClaudeSource.ParseLive(Encoding.UTF8.GetBytes(text), Now), ClaudeSource.ParseCache(root, "x"), CodexSource.ParseLimits(root, Now), CursorSource.ParseUsage(root, root, Now), AntigravitySource.ParseUsage(root, Now), CopilotSource.ParseUsage(root, Now), WindsurfSource.ParsePlan(root, Now), KiroSource.ParseUsage(root, Now), GrokSource.ParseBilling(root, Now), GrokSource.ParseCommand(root, Now), KimiSource.ParseUsage(root, Now), GLMSource.ParseUsage(root, Now), OpenCodeGoSource.ParseUsage(root, Now) }, Assert.Null);
        }
    }
}
