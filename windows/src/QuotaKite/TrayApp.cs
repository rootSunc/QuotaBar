using System.Diagnostics;
using Microsoft.Win32;

namespace QuotaKite;

internal sealed class TrayApp : ApplicationContext
{
    private readonly Control invoker = new();
    private readonly Scheduler scheduler;
    private readonly TokenCounter tokens;
    private readonly NotifyIcon icon = new();
    private readonly System.Windows.Forms.Timer updateTimer = new() { Interval = 6 * 3600 * 1000 };
    private PanelForm? panel;
    private DateTime panelClosed;
    private TrayStatus? shown;
    private string? update;
    private Settings Settings => scheduler.Settings;

    public TrayApp(bool openPanel, bool openTokens)
    {
        invoker.CreateControl();
        _ = invoker.Handle;
        scheduler = new(Post);
        scheduler.Changed += () => { UpdateIcon(); UpdatePanel(); };
        scheduler.Activity += UpdatePanel;
        icon.MouseUp += IconClicked;
        UpdateIcon();
        icon.Visible = true;
        SystemEvents.UserPreferenceChanged += PreferenceChanged;
        SystemEvents.PowerModeChanged += PowerChanged;
        scheduler.Start();
        tokens = new(Post);
        tokens.Changed += UpdatePanel;
        if (Settings.CountsTokens) tokens.Start();

        // 首次运行安装版时默认开启登录时启动，之后以用户的选择为准
        if (!Settings.LoginItemSet && LoginItem.IsInstalled) { LoginItem.Enabled = true; Settings.LoginItemSet = true; Settings.Save(); }
        updateTimer.Tick += (_, _) => CheckForUpdate();
        updateTimer.Start();
        CheckForUpdate();
        if (openPanel || openTokens) Task.Delay(1500).ContinueWith(_ => Post(openTokens ? OpenTokens : OpenPanel), TaskScheduler.Default);
    }

    private void Post(Action action)
    {
        try { invoker.BeginInvoke(action); }
        catch (InvalidOperationException) { }   // 正在退出
    }

    private void PreferenceChanged(object sender, UserPreferenceChangedEventArgs e) { if (e.Category == UserPreferenceCategory.General) Post(() => { shown = null; UpdateIcon(); panel?.Invalidate(); }); }
    private void PowerChanged(object sender, PowerModeChangedEventArgs e) { if (e.Mode == PowerModes.Resume) Task.Delay(5000).ContinueWith(_ => Post(() => scheduler.Refresh(Trigger.Timer)), TaskScheduler.Default); }   // 等网络恢复

    protected override void Dispose(bool disposing)
    {
        if (disposing)
        {
            SystemEvents.UserPreferenceChanged -= PreferenceChanged;
            SystemEvents.PowerModeChanged -= PowerChanged;
            panel?.Close();
            icon.Visible = false;
            icon.Dispose();
            updateTimer.Dispose();
            scheduler.Dispose();
            tokens.Dispose();
            invoker.Dispose();
        }
        base.Dispose(disposing);
    }

    // 托盘

    private void UpdateIcon()
    {
        var status = TrayStatus.From(scheduler.Rows, update, DateTimeOffset.UtcNow);
        if (status.Equals(shown)) return;
        shown = status;
        var old = icon.Icon;
        icon.Icon = TrayIcon.Create(status);
        icon.Text = status.Tooltip;
        old?.Dispose();
    }

    private void IconClicked(object? sender, MouseEventArgs e)
    {
        if (e.Button == MouseButtons.Right)
        {
            Native.SetForegroundWindow(invoker.Handle);   // 否则点别处时菜单不会消失
            Menu().Show(Cursor.Position);
        }
        else if (e.Button == MouseButtons.Left && panel == null && DateTime.UtcNow - panelClosed > TimeSpan.FromMilliseconds(300)) OpenPanel();   // 面板开着时，点图标会先让它失去焦点而关闭
    }

    private void CheckForUpdate()
    {
        if (!Settings.ChecksForUpdates) return;
        Task.Run(() => UpdateChecker.Check(Program.Version)).ContinueWith(task => Post(() =>
        {
            if (!task.IsCompletedSuccessfully || !Settings.ChecksForUpdates) return;
            update = task.Result;
            UpdateIcon();
        }), TaskScheduler.Default);
    }

    // 面板

    private void OpenPanel()
    {
        if (panel != null) return;
        panel = new PanelForm(Cursor.Position, () => scheduler.Refresh(Trigger.Manual), tokens.Refresh, (control, point) => ShowMenu(Menu(), control, point), (control, point) =>
        {
            var menu = NewMenu();
            FillAddMenu(menu.Items);
            ShowMenu(menu, control, point);
        });
        panel.FormClosed += (_, _) => { panel = null; panelClosed = DateTime.UtcNow; };
        UpdatePanel();
        panel.Show();
        UpdatePanel();   // 显示后才知道所在屏幕的缩放比例
        panel.Activate();
        Native.SetForegroundWindow(panel.Handle);
        scheduler.Refresh(Trigger.Open);
    }

    private void OpenTokens() { OpenPanel(); panel?.Switch(toTokens: true); }

    /// 菜单打开期间面板不关闭
    private void ShowMenu(ContextMenuStrip menu, Control control, Point point)
    {
        if (panel is { } open)
        {
            open.KeepOpen = true;
            menu.Closed += (_, _) => { open.KeepOpen = false; if (!open.IsDisposed && Form.ActiveForm != open) open.Activate(); };
        }
        menu.Show(control, point);
    }

    private void UpdatePanel() => panel?.Show(scheduler, tokens);

    // 菜单

    private ContextMenuStrip NewMenu()
    {
        var menu = new ContextMenuStrip();
        menu.Closed += (_, _) => Post(menu.Dispose);
        return menu;
    }

    private ContextMenuStrip Menu()
    {
        var menu = NewMenu();
        var items = menu.Items;
        if (update is { } version)
        {
            Add(items, L($"Download QuotaKite {version}…", $"下载 QuotaKite {version}…"), () => OpenWebsite(UpdateChecker.ReleasePage(version)));
            items.Add(new ToolStripSeparator());
        }
        Add(items, L("Refresh Now", "立即刷新"), () => scheduler.Refresh(Trigger.Manual));
        if (tokens.IsEnabled) Add(items, L("Token Usage", "Token 用量"), OpenTokens);
        items.Add(new ToolStripSeparator());

        var accounts = Submenu(items, L("Accounts", "账户"));
        foreach (var account in scheduler.AllAccounts)
        {
            var name = scheduler.Name(account);
            AccountMenu(Submenu(accounts.DropDownItems, Plain(account.Provider.Name() + (name == "" ? "" : " · " + name))).DropDownItems, account);
        }
        accounts.Enabled = accounts.HasDropDownItems;
        FillAddMenu(Submenu(items, L("Add Tool or Account", "添加工具或账户")).DropDownItems);
        items.Add(new ToolStripSeparator());

        var connected = ClaudePlugin.IsInstalled;
        Add(items, connected ? L("Disconnect Claude Code Live Data…", "断开 Claude Code 实时数据…") : L("Connect Claude Code Live Data…", "连接 Claude Code 实时数据…"), () => TogglePlugin(connected));
        var startup = LoginItem.Enabled;
        Add(items, L("Launch at Login", "登录时启动"), () => LoginItem.Enabled = !startup, startup);
        Add(items, L("Count Token Usage", "统计 Token 用量"), () =>
        {
            Settings.CountsTokens = !Settings.CountsTokens;
            Settings.Save();
            if (Settings.CountsTokens) tokens.Start(); else tokens.Stop();
            UpdatePanel();
        }, Settings.CountsTokens);
        Add(items, L("Check for Updates Automatically", "自动检查更新"), () =>
        {
            Settings.ChecksForUpdates = !Settings.ChecksForUpdates;
            Settings.Save();
            update = null;
            UpdateIcon();
            CheckForUpdate();
        }, Settings.ChecksForUpdates);
        var languages = Submenu(items, "Language / 语言");
        foreach (var language in Enum.GetValues<Language>()) Add(languages.DropDownItems, QuotaKite.Text.Name(language), () => SetLanguage(language), language == QuotaKite.Text.Current);
        items.Add(new ToolStripSeparator());
        Add(items, L("Quit QuotaKite", "退出 QuotaKite"), ExitThread);
        return menu;
    }

    /// 检测到的工具可以再加账户；没检测到的列在下面，由用户手动添加
    private void FillAddMenu(ToolStripItemCollection items)
    {
        void Entries(Provider provider)
        {
            var hosts = provider.KeyHosts();
            if (hosts.Length == 0) Add(items, provider.Name() + "…", () => AddAccount(provider));
            foreach (var (name, host) in hosts) Add(items, name + "…", () => AddKey(provider, name, host));
        }
        var detected = scheduler.AllAccounts.Select(account => account.Provider).ToHashSet();
        foreach (var provider in ProviderInfo.All.Where(provider => detected.Contains(provider) && (provider.CanAddAccounts() || provider.KeyHosts().Length > 0))) Entries(provider);
        var missing = ProviderInfo.All.Where(provider => !detected.Contains(provider)).ToList();
        if (missing.Count == 0) return;
        if (items.Count > 0) items.Add(new ToolStripSeparator());
        items.Add(new ToolStripMenuItem(L("Not Detected on This PC", "本机未检测到")) { Enabled = false });
        missing.ForEach(Entries);
    }

    private static void OpenWebsite(string url) => Process.Start(new ProcessStartInfo(url) { UseShellExecute = true })?.Dispose();

    /// 菜单文字里的 & 表示快捷键，账户名里的要写两遍
    private static string Plain(string text) => text.Replace("&", "&&");
    private static ToolStripMenuItem Submenu(ToolStripItemCollection items, string title) { var item = new ToolStripMenuItem(title); items.Add(item); return item; }
    private void Add(ToolStripItemCollection items, string title, Action action, bool isChecked = false)
    {
        var item = new ToolStripMenuItem(title) { Checked = isChecked };
        item.Click += (_, _) => Post(action);   // 等菜单关闭后再执行，对话框才能得到焦点
        items.Add(item);
    }

    private void SetLanguage(Language language)
    {
        QuotaKite.Text.Current = Settings.Language = language;
        Settings.Save();
        shown = null;
        UpdateIcon();
        UpdatePanel();
        scheduler.Refresh(Trigger.Timer);   // 账户的默认名称在扫描时生成
    }

    private void AccountMenu(ToolStripItemCollection items, Account account)
    {
        var key = account.Key;
        bool inTray = scheduler.IsInTray(account), hidden = Settings.Hidden.Contains(key);
        Add(items, L("Show in Tray Icon", "参与托盘图标显示"), () => { Settings.Tray[key] = !inTray; scheduler.SaveSettings(); }, inTray);
        Add(items, L("Show in Panel", "在面板中显示"), () =>
        {
            if (hidden) Settings.Hidden.Remove(key); else Settings.Hidden.Add(key);
            scheduler.SaveSettings();
            if (hidden) scheduler.Refresh(Trigger.Timer);
        }, !hidden);
        Add(items, L("Rename…", "改名…"), () =>
        {
            if (Dialogs.Ask(L("Account Name", "账户名称"), L("Leave empty to restore the default name.", "留空则恢复默认名称。"), scheduler.Name(account)) is not { } name) return;
            if (name == "") Settings.Names.Remove(key); else Settings.Names[key] = name;
            scheduler.SaveSettings();
        });
        var saved = account is { Provider: Provider.Cursor, IsCurrent: false };
        if (account.Home == null && !saved && !KeyStore.Owns(account)) return;
        items.Add(new ToolStripSeparator());
        Add(items, L("Remove…", "移除…"), () =>
        {
            if (!Dialogs.Confirm(L("Remove this account?", "移除这个账户？"), L("This only deletes the sign-in saved by QuotaKite. Sign-ins elsewhere aren't affected.", "只会删除 QuotaKite 保存的这份登录，不影响其他位置的登录。"), L("Remove", "移除"))) return;
            Settings.Cursor.RemoveAll(login => saved && login.Id == account.Id);
            Settings.Keys.RemoveAll(entry => entry.Provider == account.Provider && entry.Id == account.Id);
            scheduler.SaveSettings();
            Task.Run(() => AccountSetup.Remove(account)).ContinueWith(_ => Post(() => scheduler.Refresh(Trigger.Timer)), TaskScheduler.Default);
        });
    }

    // 添加账户与 Claude 插件

    /// 填写 API 密钥。先向官方接口查一次，被拒绝就不保存
    private void AddKey(Provider provider, string name, string? host)
    {
        var title = L($"Add {name}", $"添加 {name}");
        if (Dialogs.Ask(title, L("If you sign in with the official tool, QuotaKite finds it automatically. Otherwise, paste an API key from your plan. It's stored in Windows Credential Manager and sent only to the official service.", "用官方工具登录后，QuotaKite 会自动识别。也可以在这里粘贴套餐的 API 密钥：只保存在 Windows 凭据管理器，只发给官方服务。"), "", secret: true) is not { } key) return;
        if (!KeyStore.IsValid(key)) { Dialogs.Tell(L("Invalid key", "密钥无效"), L("Check that you copied the whole key.", "请检查是否复制完整。")); return; }
        var account = new Account(provider, KeyStore.Id(key, host), name, null, true);
        Task.Run(() => ManualSetup.AddKey(key, account)).ContinueWith(task => Post(() =>
        {
            if ((task.IsCompletedSuccessfully ? task.Result : Failure.QueryFailed.Text) is { } problem) { Dialogs.Tell(L($"Couldn't add {name}", $"无法添加 {name}"), problem); return; }
            Settings.Keys.RemoveAll(entry => entry.Provider == provider && entry.Id == account.Id);
            Settings.Keys.Add(new(provider, account.Id, name));
            scheduler.SaveSettings();
            scheduler.Refresh(Trigger.Timer);
        }), TaskScheduler.Default);
    }

    private void AddAccount(Provider provider)
    {
        if (!provider.CanAddAccounts())
        {
            if (Dialogs.Confirm(L($"{provider.Name()} wasn't detected", $"没有检测到 {provider.Name()}"), L($"Install the official {provider.Name()} app or command-line tool and sign in. QuotaKite finds it automatically within 5 minutes, or when you refresh.", $"请安装官方的 {provider.Name()} 应用或命令行工具并登录。QuotaKite 会在 5 分钟内自动识别，点刷新可以立即检测。"), L("Open Website", "打开官网"))) OpenWebsite(provider.Website());
            return;
        }
        if (!Dialogs.Confirm(L($"Add {provider.Name()} account", $"添加 {provider.Name()} 账户"), AccountSetup.Explanation(provider), L("Sign in", "登录"))) return;
        if (provider == Provider.Cursor && CursorSource.HasCliLogin)
        {
            if (CursorSource.SaveCurrent() is not { } saved) { Dialogs.Tell(L("Couldn't save the current Cursor sign-in", "无法保存当前的 Cursor 登录"), L("Nothing was changed.", "未做任何更改。")); return; }
            Settings.Cursor.RemoveAll(login => login.Id == saved.Id);
            Settings.Cursor.Add(saved);
            scheduler.SaveSettings();
        }
        Task.Run(() => AccountSetup.Login(provider, () => Post(() => scheduler.Refresh(Trigger.Timer)))).ContinueWith(task => Post(() =>
        {
            if (task.Result is { } problem) Dialogs.Tell(L("Couldn't start sign-in", "无法开始登录"), problem);
        }), TaskScheduler.Default);
    }

    private void TogglePlugin(bool connected)
    {
        var message = connected
            ? L("This uninstalls the quotakite plugin from Claude Code. Claude quotas will then update only occasionally.", "将从 Claude Code 卸载 quotakite 插件。之后 Claude 额度只能不定时更新。")
            : L("This installs the quotakite plugin in Claude Code. It only writes your 5-hour and weekly usage percentages and reset times to this PC. It doesn't read conversations or change your status line. Takes effect in new sessions.", "将在 Claude Code 中安装 quotakite 插件。它只把 5 小时和每周的已用百分比、重置时间写到本机，不读取对话，也不改状态栏设置。新开的会话生效。");
        if (!Dialogs.Confirm(connected ? L("Disconnect Claude Code?", "断开 Claude Code？") : L("Connect Claude Code?", "连接 Claude Code？"), message, connected ? L("Disconnect", "断开") : L("Connect", "连接"))) return;
        Task.Run(() => connected ? ClaudePlugin.Uninstall() : ClaudePlugin.Install()).ContinueWith(task => Post(() =>
        {
            if (task.Result is { } problem) Dialogs.Tell(L("Couldn't finish", "操作没有完成"), problem);
        }), TaskScheduler.Default);
    }
}
