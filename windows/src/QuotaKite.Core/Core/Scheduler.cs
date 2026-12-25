namespace QuotaKite;

public enum Trigger { Event, Timer, Open, Manual }

/// 所有状态都在界面线程，由 post 送回；读文件走 quick，联网和子进程走 slow，两者各自串行。
public sealed class Scheduler(Action<Action> post) : IDisposable
{
    public IReadOnlyList<Row> Rows { get; private set; } = [];
    public bool IsLoaded { get; private set; }
    public Settings Settings { get; } = Settings.Load();
    public event Action? Changed;
    /// 开始或结束一次查询
    public event Action? Activity;
    public bool IsRefreshing => inFlight.Count > 0;

    private static readonly TimeSpan Second = TimeSpan.FromSeconds(1);
    private readonly Worker quick = new(), slow = new();
    private readonly Dictionary<Provider, List<Account>> accounts = [];
    private readonly Dictionary<string, Reading> readings = Cache.Load();
    private readonly Dictionary<string, Failure> errors = [];
    private readonly Dictionary<string, int> failures = [];
    private readonly Dictionary<string, (DateTimeOffset Until, bool ByServer)> blocked = [];
    private readonly HashSet<string> inFlight = [];
    private readonly Dictionary<Provider, DateTimeOffset> lastScan = [], quietUntil = [];
    private readonly HashSet<Provider> pendingScan = [];
    /// 值为 null 表示变化太多、系统没能列全，要完整检查一遍
    private readonly Dictionary<Provider, HashSet<string>?> changedFiles = [];
    private readonly Dictionary<string, (Provider Provider, FileSystemWatcher Watcher)> watchers = [];
    private Timer? timer;
    private bool cacheDirty, disposed;

    /// 按顺序执行的后台任务
    private sealed class Worker
    {
        private Task last = Task.CompletedTask;
        public void Run(Action action) => last = last.ContinueWith(_ => action(), CancellationToken.None, TaskContinuationOptions.None, TaskScheduler.Default);
    }

    /// 决定某个账户现在要不要联网查询。返回 null 表示不查，否则为距离可以查询的时间（0 = 现在）。
    public static TimeSpan? DelayUntilQuery(TimeSpan age, bool hasExpiredWindow, bool isCurrent, TimeSpan? eventGap, TimeSpan maxAge, Trigger trigger)
    {
        switch (trigger)
        {
            case Trigger.Manual: return age >= 10 * Second ? TimeSpan.Zero : null;
            case Trigger.Event:
                if (eventGap is not { } wait || !isCurrent) return null;
                return age >= wait ? TimeSpan.Zero : wait - age;   // 间隔没到就推迟，不丢最后一次变化
            default:
                var limit = !isCurrent ? TimeSpan.FromHours(6) : trigger == Trigger.Open || hasExpiredWindow ? eventGap ?? TimeSpan.FromMinutes(5) : maxAge;
                return age >= limit ? TimeSpan.Zero : null;
        }
    }

    public void Start()
    {
        timer = new Timer(_ => post(() => { Flush(); Refresh(Trigger.Timer); }), null, TimeSpan.FromMinutes(5), TimeSpan.FromMinutes(5));
        Refresh(Trigger.Timer);
    }

    public void Refresh(Trigger trigger)
    {
        if (disposed) return;
        if (trigger != Trigger.Event) Rewatch();
        foreach (var provider in ProviderInfo.All) Scan(provider, trigger);
    }

    /// 把待写的缓存落盘
    public void Flush() { if (cacheDirty) { cacheDirty = false; Cache.Save(readings); } }

    /// 设置改动后调用
    public void SaveSettings() { Settings.Save(); Rebuild(); }

    public void Dispose()
    {
        disposed = true;
        timer?.Dispose();
        foreach (var (_, watcher) in watchers.Values) watcher.Dispose();
        Flush();
    }

    // 扫描

    private void Scan(Provider provider, Trigger trigger)
    {
        var now = DateTimeOffset.UtcNow;
        if (trigger == Trigger.Event && lastScan.TryGetValue(provider, out var last) && now - last < 2 * Second) { ScanLater(provider, last + 2 * Second - now); return; }
        lastScan[provider] = now;
        var source = Source.All[provider];
        var settings = Settings.Copy();
        IReadOnlySet<string>? changed = trigger != Trigger.Event ? null : changedFiles.TryGetValue(provider, out var files) ? files : new HashSet<string>();
        changedFiles.Remove(provider);
        quick.Run(() =>
        {
            List<Account> found = [];
            List<Reading?> local = [];
            try
            {
                found = source.Discover(settings).DistinctBy(account => account.Key).ToList();   // 同一账户登录在多处时只留第一处
                local = found.Select(account => source.Local(account, settings, changed)).ToList();
            }
            catch (Exception e) when (e is IOException or UnauthorizedAccessException or InvalidOperationException) { }
            while (local.Count < found.Count) local.Add(null);
            post(() => Merge(provider, found, local, trigger));
        });
    }

    private void ScanLater(Provider provider, TimeSpan delay)
    {
        if (!pendingScan.Add(provider)) return;
        Task.Delay(delay < 0.05 * Second ? 0.05 * Second : delay).ContinueWith(_ => post(() => { pendingScan.Remove(provider); if (!disposed) Scan(provider, Trigger.Event); }), TaskScheduler.Default);
    }

    private void Merge(Provider provider, List<Account> found, List<Reading?> local, Trigger trigger)
    {
        if (disposed) return;
        var source = Source.All[provider];
        accounts[provider] = found;
        NoteLogins(provider, found);
        foreach (var (account, reading) in found.Zip(local))
            if (reading != null && (!readings.TryGetValue(account.Key, out var old) || reading.At > old.At)) Store(reading, account);
        Rebuild();

        var now = DateTimeOffset.UtcNow;
        foreach (var account in found.Where(account => !Settings.Hidden.Contains(account.Key) && !inFlight.Contains(account.Key)))
        {
            if (blocked.TryGetValue(account.Key, out var block) && block.Until > now && (block.ByServer || trigger != Trigger.Manual)) continue;
            var reading = readings.GetValueOrDefault(account.Key);
            if (DelayUntilQuery(reading == null ? TimeSpan.MaxValue : now - reading.At, reading?.Windows.Any(w => w.IsExpired(now)) == true, account.IsCurrent, source.EventGap, source.MaxAge, trigger) is not { } delay) continue;
            if (delay > TimeSpan.Zero) ScanLater(provider, delay); else Query(account, source);
        }
    }

    /// 记录 Codex 目录里换过账户的时间，之前的日志不算在新账户上
    private void NoteLogins(Provider provider, List<Account> found)
    {
        if (provider != Provider.Codex) return;
        foreach (var account in found)
        {
            var folder = CodexSource.Root(account.Home);
            var seen = Settings.Seen.GetValueOrDefault(folder);
            if (seen?.Id == account.Id) continue;
            Settings.Seen[folder] = new(account.Id, seen == null ? DateTimeOffset.MinValue : DateTimeOffset.UtcNow);
            Settings.Save();
        }
    }

    private void Query(Account account, Source source)
    {
        inFlight.Add(account.Key);
        Activity?.Invoke();
        slow.Run(() =>
        {
            FetchResult result;
            try { result = source.Remote(account); }
            catch (Exception) { result = Failure.QueryFailed; }   // 一家出错不能影响其他几家
            post(() =>
            {
                if (disposed) return;
                inFlight.Remove(account.Key);
                if (source.WritesWhenQueried) quietUntil[account.Provider] = DateTimeOffset.UtcNow + 3 * Second;
                Finish(account, result);
                Activity?.Invoke();
            });
        });
    }

    private void Finish(Account account, FetchResult result)
    {
        var key = account.Key;
        if (result.Reading is { } reading)
        {
            failures.Remove(key);
            blocked.Remove(key);
            Store(reading, account);
        }
        else
        {
            errors[key] = result.Error!;
            var count = failures[key] = failures.GetValueOrDefault(key) + 1;
            blocked[key] = (DateTimeOffset.UtcNow + (result.RetryAfter ?? TimeSpan.FromMinutes(Math.Min(60, Math.Pow(2, Math.Min(count, 6))))), result.RetryAfter != null);
        }
        Rebuild();
    }

    private void Store(Reading reading, Account account)
    {
        errors.Remove(account.Key);
        readings[account.Key] = reading;
        cacheDirty = true;
    }

    // 界面数据

    /// 含隐藏的账户，供菜单使用
    public IEnumerable<Account> AllAccounts => ProviderInfo.All.SelectMany(provider => accounts.GetValueOrDefault(provider) ?? []);
    public string Name(Account account) => Settings.Names.GetValueOrDefault(account.Key, account.Label);
    public bool IsInTray(Account account) => Settings.Tray.GetValueOrDefault(account.Key, account.IsCurrent);

    private void Rebuild()
    {
        var now = DateTimeOffset.UtcNow;
        var rows = AllAccounts.Where(account => !Settings.Hidden.Contains(account.Key)).Select(account =>
        {
            var reading = readings.GetValueOrDefault(account.Key);
            var fresh = Source.All[account.Provider].MaxAge + TimeSpan.FromMinutes(10);
            var limit = !account.IsCurrent ? TimeSpan.FromHours(12) : fresh > TimeSpan.FromMinutes(20) ? fresh : TimeSpan.FromMinutes(20);
            return new Row(account, Name(account), IsInTray(account), reading, errors.GetValueOrDefault(account.Key), reading != null && now - reading.At > limit);
        }).ToList();
        var loaded = accounts.Count == ProviderInfo.All.Length;
        if (loaded == IsLoaded && rows.SequenceEqual(Rows)) return;
        Rows = rows;
        IsLoaded = loaded;
        Changed?.Invoke();
    }

    // 监听目录

    /// 系统只能监听已存在的目录，所以每次刷新时补上新出现的
    private void Rewatch()
    {
        try { Directory.CreateDirectory(Paths.ClaudeLive); } catch (Exception e) when (e is IOException or UnauthorizedAccessException) { }
        var wanted = ProviderInfo.All.SelectMany(provider => Source.All[provider].Watched.Select(folder => (provider, folder))).Where(x => Directory.Exists(x.folder)).ToList();
        foreach (var gone in watchers.Keys.Except(wanted.Select(x => x.folder)).ToList()) Unwatch(gone);
        foreach (var (provider, folder) in wanted.Where(x => !watchers.ContainsKey(x.folder)))
        {
            try
            {
                var watcher = new FileSystemWatcher(folder) { IncludeSubdirectories = true, InternalBufferSize = 65536, NotifyFilter = NotifyFilters.FileName | NotifyFilters.LastWrite | NotifyFilters.Size };
                FileSystemEventHandler handler = (_, e) => post(() => FileChanged(provider, e.FullPath));
                watcher.Changed += handler;
                watcher.Created += handler;
                watcher.Renamed += (_, e) => post(() => FileChanged(provider, e.FullPath));
                watcher.Error += (_, _) => post(() => { Unwatch(folder); FileChanged(provider, null); });   // 下次刷新时重新监听
                watcher.EnableRaisingEvents = true;
                watchers[folder] = (provider, watcher);
            }
            catch (Exception e) when (e is IOException or ArgumentException or UnauthorizedAccessException) { }
        }
    }

    private void Unwatch(string folder) { if (watchers.Remove(folder, out var entry)) entry.Watcher.Dispose(); }

    private void FileChanged(Provider provider, string? path)
    {
        if (disposed) return;
        if (Source.All[provider].WritesWhenQueried && (inFlight.Any(key => key.StartsWith(provider + ":", StringComparison.Ordinal)) || quietUntil.GetValueOrDefault(provider) > DateTimeOffset.UtcNow)) return;
        if (path == null) changedFiles[provider] = null;
        else if (!changedFiles.TryGetValue(provider, out var files)) changedFiles[provider] = [path];
        else files?.Add(path);
        // 连续写入会触发很多次；已经排了一次扫描就等它
        if (!pendingScan.Contains(provider)) Scan(provider, Trigger.Event);
    }
}
