using System.Runtime.InteropServices;
using System.Text;
using static QuotaKite.Json;

namespace QuotaKite.Tests;

public sealed class RuleTests : IDisposable
{
    private static readonly DateTimeOffset Now = DateTimeOffset.FromUnixTimeSeconds(1_798_000_000);
    private readonly string folder = Directory.CreateTempSubdirectory("quotakite-").FullName;
    private readonly (string, string, string) paths = (Paths.Home, Paths.Roaming, Paths.Local);

    public RuleTests()
    {
        Text.Current = Language.Zh;
        Paths.Home = folder;
        Paths.Roaming = Path.Combine(folder, "AppData", "Roaming");
        Paths.Local = Path.Combine(folder, "AppData", "Local");
    }
    public void Dispose()
    {
        Text.Current = Language.En;
        (Paths.Home, Paths.Roaming, Paths.Local) = paths;
        Directory.Delete(folder, recursive: true);
    }

    private static Window Hours(Kind kind, double? used, double? hours) => new(kind, used, hours is { } h ? Now.AddHours(h) : null);
    private static Row Row(Provider provider, bool inTray, params Window[] windows) => new(new(provider, "x", "", null, inTray), "", inTray, new(windows, Now));
    private void Write(string text, params string[] path)
    {
        var file = Path.Combine([folder, .. path]);
        Directory.CreateDirectory(Path.GetDirectoryName(file)!);
        File.WriteAllText(file, text);
    }

    [Fact]
    public void StorageNamePreservesOnlyRecognizedSettings()
    {
        Assert.Equal("QuotaKite", Paths.ResolveStorageName(Paths.Local));
        Write("{}", "AppData", "Local", "QuotaBar", "settings.json");
        Assert.Equal("QuotaKite", Paths.ResolveStorageName(Paths.Local));
        Write("""{"Names":{},"Hidden":[],"Tray":{},"Cursor":[],"Seen":{}}""", "AppData", "Local", "QuotaBar", "settings.json");
        Assert.Equal("QuotaBar", Paths.StorageName);
        Assert.Equal(Path.Combine(Paths.Local, "QuotaBar", "accounts", "codex"), Paths.Accounts(Provider.Codex));
        Assert.Equal(Path.Combine(Paths.Local, "QuotaKite", "claude"), Paths.ClaudeLive);
        Write("{}", "AppData", "Local", "QuotaKite", "settings.json");
        Assert.Equal("QuotaKite", Paths.ResolveStorageName(Paths.Local));
    }

    [Fact]
    public void WindowStates()
    {
        Assert.True(Hours(Kind.FiveHour, 60, 0.9).IsEnding(Now));
        Assert.False(Hours(Kind.FiveHour, 60, 1.1).IsEnding(Now));
        Assert.True(Hours(Kind.Daily, 60, 3).IsEnding(Now));
        Assert.False(Hours(Kind.Weekly, 60, 25).IsEnding(Now));
        Assert.True(Hours(Kind.Monthly, 0, 71).IsEnding(Now));
        Assert.False(Hours(Kind.FiveHour, 100, 0.5).IsEnding(Now));   // 已用完，没有剩余可提醒
        Assert.True(Hours(Kind.FiveHour, 60, -1).IsIdle(Now));        // 过了重置时间按 0% 算
        Assert.False(Hours(Kind.Monthly, null, 5).IsIdle(Now));       // 不限量不是 0%
        Assert.False(Hours(Kind.Weekly, 95, -1).IsHigh(Now));
        Assert.True(Hours(Kind.FiveHour, 0, 5).IsNotStarted(Now));
        Assert.True(Hours(Kind.FiveHour, 0, null).IsNotStarted(Now));
        Assert.False(Hours(Kind.FiveHour, 0, 3).IsNotStarted(Now));
        Assert.Equal([Kind.FiveHour, Kind.Daily, Kind.Weekly, Kind.Monthly, Kind.Other], new[] { 18000d, 86400, 604800, 2592000, 0 }.Select(WindowKinds.WindowKind));
    }

    [Fact]
    public void SummaryAndTray()
    {
        Row[] rows =
        [
            Row(Provider.Claude, true, Hours(Kind.FiveHour, 30, 0.5), Hours(Kind.Weekly, 0, 96)),
            Row(Provider.Claude, false, Hours(Kind.Weekly, 90, 96)),
            Row(Provider.Cursor, true, Hours(Kind.Weekly, 70, 0)),
            Row(Provider.Copilot, true, Hours(Kind.Monthly, null, null)),
        ];
        var claude = new Summary(rows[..2], Now);
        Assert.Equal(30, claude.Headline?.Used);   // 大数字优先看当前账户
        Assert.Equal(["每周 90%", "5 小时 剩 30 分", "每周 0%"], claude.Tags.Select(tag => tag.Text));
        Assert.Equal(["每周 0%", "待刷新"], new Summary(rows[2..3], Now).Tags.Select(tag => tag.Text));
        Assert.Null(new Summary(rows[3..], Now).Headline);

        var status = TrayStatus.From(rows, null, Now);
        Assert.Equal([(Provider.Claude, 30), (Provider.Cursor, 0)], status.Bars);
        Assert.Equal("Claude 30%\nGrok / Cursor 0%", status.Tooltip);
        Assert.NotEqual(status, status with { Update = "9.9" });

        var many = TrayStatus.From(ProviderInfo.All.Select((provider, index) => Row(provider, true, Hours(Kind.Weekly, index * 8, 96))).ToList(), "10.20.30", Now);
        Assert.Equal([Provider.Kimi, Provider.WorkBuddy, Provider.GLM, Provider.OpenCodeGo], many.Visible.Select(bar => bar.Provider));
        Assert.InRange(many.Tooltip.Length, 60, 127);   // 超过会让系统报错
    }

    [Fact]
    public void Languages()
    {
        var failure = Failure.MissingTool("gh");
        Assert.Equal("未找到 gh 命令", failure.Text);
        Assert.Equal("1 天 1 时", Format.Countdown(Now.AddHours(25), Now));
        Text.Current = Language.En;
        Assert.Equal("gh command not found", failure.Text);   // 切换后已有的错误也要换语言
        Assert.Equal("1d 1h", Format.Countdown(Now.AddHours(25), Now));
        Assert.Equal("2h ago", Format.Ago(Now.AddHours(-2), Now));
        Assert.Equal("Gemini Weekly", new Window(Kind.Weekly, 1, null, "Gemini").Label);
    }

    [Fact]
    public void QueryTiming()
    {
        static double? Delay(double age, Trigger trigger, bool current = true, double? gap = 60, bool expired = false) =>
            Scheduler.DelayUntilQuery(TimeSpan.FromSeconds(age), expired, current, gap is { } g ? TimeSpan.FromSeconds(g) : null, TimeSpan.FromSeconds(900), trigger)?.TotalSeconds;
        Assert.Equal(40, Delay(20, Trigger.Event));   // 间隔没到要推迟，不能丢
        Assert.Equal(0, Delay(61, Trigger.Event));
        Assert.Null(Delay(999, Trigger.Event, gap: null));
        Assert.Null(Delay(999, Trigger.Event, current: false));
        Assert.Null(Delay(800, Trigger.Timer));
        Assert.Equal(0, Delay(901, Trigger.Timer));
        Assert.Equal(0, Delay(100, Trigger.Timer, expired: true));
        Assert.Null(Delay(3600, Trigger.Timer, current: false));
        Assert.Equal(0, Delay(6 * 3600, Trigger.Timer, current: false));
        Assert.Null(Delay(5, Trigger.Manual));
        Assert.Equal(TimeSpan.Zero, Scheduler.DelayUntilQuery(TimeSpan.MaxValue, false, true, null, TimeSpan.FromMinutes(1), Trigger.Timer));
    }

    [Fact]
    public void Updates()
    {
        Assert.Equal("0.10.0", UpdateChecker.Newer("v0.10.0", "0.9.3"));
        Assert.Equal("1.0.1", UpdateChecker.Newer("v1.0.1", "1.0"));
        Assert.Null(UpdateChecker.Newer("v1.0", "1.0.0"));
        Assert.Null(UpdateChecker.Newer("v0.2.0", "0.3.0"));
        Assert.Null(UpdateChecker.Newer("nightly/../x", "0.3.0"));
        Assert.Null(UpdateChecker.Newer("v+1.0", "0.3.0"));
    }

    [Fact]
    public void WeeklyUpdateCheckSurvivesRestart()
    {
        Assert.Equal(TimeSpan.Zero, UpdateChecker.Delay(null, Now));
        Assert.Equal(TimeSpan.FromSeconds(604800), UpdateChecker.Delay(Now, Now));
        Assert.Equal(TimeSpan.FromSeconds(1), UpdateChecker.Delay(Now.AddSeconds(-604799), Now));
        Assert.Equal(TimeSpan.Zero, UpdateChecker.Delay(Now.AddSeconds(-604800), Now));
        Assert.Equal(TimeSpan.Zero, UpdateChecker.Delay(Now.AddSeconds(60), Now));

        var release = new UpdateChecker.Release("v0.10.0", null);
        new Settings { LastUpdateCheck = Now.AddHours(-6), LatestRelease = release }.Save();
        var saved = Settings.Load();
        Assert.Equal(TimeSpan.FromSeconds(583200), UpdateChecker.Delay(saved.LastUpdateCheck, Now));
        Assert.Equal(release, UpdateChecker.Available(saved, "0.9.3"));
        Assert.Null(UpdateChecker.Available(saved, "0.10.0"));
        saved.ChecksForUpdates = false;
        Assert.Null(UpdateChecker.Available(saved, "0.9.3"));
    }

    [Fact]
    public void UpdateAsset()
    {
        const string digest = "sha256:ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad";
        const string asset = UpdateChecker.Release.Asset;
        var release = UpdateChecker.ParseRelease(Parse($$"""
            {"tag_name":"v0.10.0","assets":[
                {"name":"{{asset}}.sha256","digest":"ignored"},
                {"name":"{{asset}}","digest":"{{digest}}","browser_download_url":"https://example.com/other"}]}
            """));
        Assert.NotNull(release);
        Assert.Equal("0.10.0", release.Version);
        Assert.Equal("https://github.com/rootSunc/QuotaKite/releases/download/v0.10.0/QuotaKite-Setup.exe", release.Download);
        Assert.True(release.Verifies(new MemoryStream("abc"u8.ToArray())));
        Assert.False(release.Verifies(new MemoryStream("changed"u8.ToArray())));
        var missing = UpdateChecker.ParseRelease(Parse("""{"tag_name":"0.10.0"}"""));
        Assert.NotNull(missing);
        Assert.Null(missing.Digest);
        Assert.Equal("https://github.com/rootSunc/QuotaKite/releases/tag/0.10.0", missing.Page);
        Assert.Null(UpdateChecker.ParseRelease(Parse($$"""{"tag_name":"v0.10.0","assets":[{"name":"{{asset}}","digest":"sha256:abc"}]}"""))?.Digest);
        Assert.Null(UpdateChecker.ParseRelease(Parse("""{"tag_name":"nightly/../x"}""")));
    }

    [Fact]
    public void SettingsAndCacheRoundTrip()
    {
        var settings = new Settings { Language = Language.Zh };
        settings.Names["Claude:x"] = "工作";
        settings.Hidden.Add("Codex:y");
        settings.Seen["dir"] = new("a", Now);
        settings.Save();
        var loaded = Settings.Load();
        Assert.Equal(("工作", Language.Zh, true), (loaded.Names["Claude:x"], loaded.Language, loaded.ChecksForUpdates));
        Assert.Equal(new SeenLogin("a", Now), loaded.Seen["dir"]);
        Assert.Contains("Codex:y", loaded.Copy().Hidden);

        var reading = new Reading([Hours(Kind.FiveHour, 12.5, 2), new Window(Kind.Monthly, null, Credits: 5)], Now, "Pro");
        Cache.Save(new() { ["a"] = reading });
        Assert.Equal(reading, Cache.Load()["a"]);
        Write("{broken", "AppData", "Local", "QuotaKite", "settings.json");
        Assert.Empty(Settings.Load().Names);
    }

    [Fact]
    public void SavedKeys()
    {
        var id = KeyStore.Id("sk-test-12345", "api.z.ai");
        var account = new Account(Provider.GLM, id, "GLM", null, true);
        Assert.DoesNotContain("sk-test", id);
        Assert.True(KeyStore.Owns(account));
        Assert.Equal("api.z.ai", KeyStore.Host(account));
        Assert.All(["short", "has space in it", "quote\"injected", "中文密钥中文密钥"], key => Assert.False(KeyStore.IsValid(key)));
        var settings = new Settings { Keys = [new(Provider.GLM, id, "GLM")] }.Copy();
        Assert.Equal([account], Source.All[Provider.GLM].Discover(settings));
        Assert.Empty(Source.All[Provider.Kimi].Discover(settings));
        // 域名不在名单里的密钥不会被发出去
        Assert.Equal(Failure.SignedOut, Source.All[Provider.GLM].Remote(account with { Id = "key-0@evil.example" }).Error);
    }

    /// 从 Windows 上的实际位置找到登录
    [Fact]
    public void FindsSignIns()
    {
        static string Jwt(string claims) => "h." + Convert.ToBase64String(Encoding.UTF8.GetBytes(claims)).TrimEnd('=').Replace('+', '-').Replace('/', '_') + ".s";
        Account Only(Provider provider) => Assert.Single(Source.All[provider].Discover(new Settings()));

        Write("""{"oauthAccount":{"accountUuid":"u","organizationUuid":"o","emailAddress":"me@example.com"}}""", ".claude.json");
        Assert.Equal("Claude:u_o", Only(Provider.Claude).Key);

        var token = Jwt("""{"email":"me@example.com","https://api.openai.com/auth":{"chatgpt_user_id":"b"}}""");
        Write("{\"tokens\":{\"account_id\":\"a\",\"id_token\":\"" + token + "\"}}", ".codex", "auth.json");
        var codex = Only(Provider.Codex);
        Assert.Equal(("Codex:a_b", "me@example.com"), (codex.Key, codex.Label));
        var today = DateTime.Now;
        Write("""{"timestamp":"2026-12-24T11:00:00Z","payload":{"rate_limits":{"primary":{"used_percent":7,"window_minutes":300}}}}""" + "\n", ".codex", "sessions", $"{today:yyyy}", $"{today:MM}", $"{today:dd}", "x.jsonl");
        Assert.Equal(7, Source.All[Provider.Codex].Local(codex, new Settings(), null)?.Windows[0].Used);

        Write("{\"accessToken\":\"" + Jwt("""{"sub":"auth0|cli"}""") + "\"}", "AppData", "Roaming", "Cursor", "auth.json");
        Database(["AppData", "Roaming", "Cursor", "User", "globalStorage", "state.vscdb"], $"CREATE TABLE ItemTable(key TEXT, value BLOB); INSERT INTO ItemTable VALUES('cursorAuth/accessToken','{Jwt("""{"sub":"auth0|app"}""")}'),('cursorAuth/cachedEmail','app@example.com');");
        Assert.Equal(["Cursor:auth0|cli", "Cursor:auth0|app"], Source.All[Provider.Cursor].Discover(new Settings()).Select(account => account.Key));

        Write("github.com:\r\n    users:\r\n        me:\r\n    user: me\r\n", "AppData", "Roaming", "GitHub CLI", "hosts.yml");
        Assert.True(Only(Provider.Copilot).IsCurrent);

        const string plan = """{"planName":"Pro","quotaUsage":{"dailyRemainingPercent":40}}""";
        Database(["AppData", "Roaming", "Devin", "User", "globalStorage", "state.vscdb"], $"CREATE TABLE ItemTable(key TEXT, value BLOB); INSERT INTO ItemTable VALUES('windsurf.settings.cachedPlanInfo','{plan}');");
        Assert.Equal(60, Source.All[Provider.Windsurf].Remote(Only(Provider.Windsurf)).Reading?.Windows[0].Used);

        Database(["AppData", "Local", "kiro-cli", "data.sqlite3"], """CREATE TABLE auth_kv(key TEXT, value TEXT); INSERT INTO auth_kv VALUES('kirocli:social:token','{"access_token":"t"}');""");
        Only(Provider.Kiro);

        Database([".local", "share", "opencode", "opencode.db"], """CREATE TABLE credential(integration_id TEXT, active INT, value TEXT); INSERT INTO credential VALUES('opencode-go',1,'{"type":"api","key":"k"}'),('zai-coding-plan',0,'{"type":"api","key":"old"}');""");
        Only(Provider.OpenCodeGo);
        Assert.Empty(Source.All[Provider.GLM].Discover(new Settings()));   // 已停用的登录不算

        string[] shared = ["AppData", "Local", "CodeBuddyExtension", "Data", "Public", "auth"];
        Write("""{"account":{"uid":"w"},"auth":{"accessToken":{"$wbEncrypted":1,"envelope":"x"}}}""", ".workbuddy", "auth", "workbuddy-desktop.info");
        Write("""{"account":{"uid":"c"},"auth":{"accessToken":"t","domain":"evil.example"}}""", [.. shared, "Tencent-Cloud.coding-copilot.info"]);
        var buddies = Source.All[Provider.WorkBuddy].Discover(new Settings()).ToList();
        Assert.Equal(["WorkBuddy:workbuddy_w", "WorkBuddy:codebuddy_c"], buddies.Select(account => account.Key));
        Assert.All(buddies, account => Assert.Equal(Failure.TokensOnly, Source.All[Provider.WorkBuddy].Remote(account).Error));   // 加密的登录和陌生域名都不联网
        Write("", ".workbuddy", "auth", "workbuddy-desktop.info.logged-out");
        Assert.Equal("CodeBuddy", Only(Provider.WorkBuddy).Label);
    }

    [Fact]
    public void Subprocess()
    {
        var windows = OperatingSystem.IsWindows();
        var shell = windows ? Environment.GetEnvironmentVariable("ComSpec")! : "/bin/sh";
        string[] Script(string onWindows, string elsewhere) => windows ? ["/d", "/c", onWindows] : ["-c", elsewhere];

        Assert.Equal("hi", Tool.Run(shell, Script("more", "cat"), TimeSpan.FromSeconds(10), input: "hi")!.Text.Trim());
        var start = DateTime.UtcNow;
        Assert.NotEqual(0, Tool.Run(shell, Script("ping -n 20 127.0.0.1", "sleep 20"), TimeSpan.FromSeconds(0.5))!.Status);
        Assert.InRange((DateTime.UtcNow - start).TotalSeconds, 0, 8);   // 超时的子进程要被结束
        Assert.Null(Tool.Run(Path.Combine(folder, "nothing"), [], TimeSpan.FromSeconds(1)));
        Assert.Null(Tool.Run(Path.Combine(folder, "x.cmd"), ["a&calc"], TimeSpan.FromSeconds(1)));

        Environment.SetEnvironmentVariable("QUOTAKITE_TEST_SECRET", "leak");
        Assert.DoesNotContain("leak", Tool.Run(shell, Script("set", "env"), TimeSpan.FromSeconds(10), new() { ["EXTRA"] = "yes" })!.Text);
    }

    [Fact]
    public void WindowsCredentials()
    {
        if (!OperatingSystem.IsWindows()) return;
        var target = "QuotaKite/test/" + Guid.NewGuid();
        var secret = new string('x', 1500);
        Assert.True(Credentials.Save(target, secret));
        Assert.Equal(secret, Credentials.Read(target));
        Credentials.Delete(target);
        Assert.Null(Credentials.Read(target));

        var account = new Account(Provider.Kimi, KeyStore.Id("test-" + target), "", null, true);
        Assert.True(KeyStore.Save("test-key-123", account));
        Assert.Equal("test-key-123", KeyStore.Read(account));
        KeyStore.Delete(account);
        Assert.Null(KeyStore.Read(account));
    }

    /// 完整走一遍：发现账户、读本地数据、收到文件变化后更新
    [Fact]
    public async Task SchedulerFollowsLiveFile()
    {
        Write("""{"oauthAccount":{"accountUuid":"u","organizationUuid":"o"}}""", ".claude.json");
        void Live(int used) => Write($$"""{"windows":[{"kind":"five_hour","percentUsed":{{used}}}]}""", "AppData", "Local", "QuotaKite", "claude", "u_o.json");
        Live(10);
        var gate = new object();
        using var scheduler = new Scheduler(action => { lock (gate) action(); });
        async Task WaitFor(double used)
        {
            for (var i = 0; i < 100; i++)
            {
                lock (gate) if (scheduler.Rows.Any(row => row.Reading?.Windows[0].Used == used)) return;
                await Task.Delay(100);
            }
            Assert.Fail($"没有等到 {used}%");
        }
        lock (gate) scheduler.Refresh(Trigger.Timer);
        await WaitFor(10);
        Live(55);
        await WaitFor(55);
    }

    [DllImport("test-sqlite")] private static extern int sqlite3_open(byte[] path, out nint database);
    [DllImport("test-sqlite")] private static extern int sqlite3_exec(nint database, byte[] query, nint callback, nint data, nint error);
    [DllImport("test-sqlite")] private static extern int sqlite3_close(nint database);
    static RuleTests() => NativeLibrary.SetDllImportResolver(typeof(RuleTests).Assembly, (_, _, _) => NativeLibrary.Load(OperatingSystem.IsWindows() ? "winsqlite3.dll" : OperatingSystem.IsMacOS() ? "/usr/lib/libsqlite3.dylib" : "libsqlite3.so.0"));

    private void Database(string[] path, string script)
    {
        var file = Path.Combine([folder, .. path]);
        Directory.CreateDirectory(Path.GetDirectoryName(file)!);
        Assert.Equal(0, sqlite3_open(Encoding.UTF8.GetBytes(file + "\0"), out var database));
        Assert.Equal(0, sqlite3_exec(database, Encoding.UTF8.GetBytes(script + "\0"), 0, 0, 0));
        sqlite3_close(database);
    }
}
