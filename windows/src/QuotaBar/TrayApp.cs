using System.Diagnostics;
using Microsoft.Win32;

namespace QuotaBar;

internal sealed class TrayApp : ApplicationContext
{
    private readonly Control invoker = new();
    private readonly Scheduler scheduler;
    private readonly NotifyIcon icon = new();
    private readonly System.Windows.Forms.Timer updateTimer = new() { Interval = 6 * 3600 * 1000 };
    private PanelForm? panel;
    private DateTime panelClosed;
    private TrayStatus? shown;
    private string? update;
    private Settings Settings => scheduler.Settings;

    public TrayApp(bool openPanel)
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

        // 首次运行安装版时默认开启登录时启动，之后以用户的选择为准
        if (!Settings.LoginItemSet && LoginItem.IsInstalled) { LoginItem.Enabled = true; Settings.LoginItemSet = true; Settings.Save(); }
        updateTimer.Tick += (_, _) => CheckForUpdate();
        updateTimer.Start();
        CheckForUpdate();
        if (openPanel) Task.Delay(1500).ContinueWith(_ => Post(OpenPanel), TaskScheduler.Default);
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
        panel = new PanelForm(Cursor.Position, () => scheduler.Refresh(Trigger.Manual), (control, point) =>
        {
            var menu = Menu();
            if (panel is { } open)
            {
                open.KeepOpen = true;
                menu.Closed += (_, _) => { open.KeepOpen = false; if (!open.IsDisposed && Form.ActiveForm != open) open.Activate(); };
            }
            menu.Show(control, point);
        });
        panel.FormClosed += (_, _) => { panel = null; panelClosed = DateTime.UtcNow; };
        UpdatePanel();
        panel.Show();
        UpdatePanel();   // 显示后才知道所在屏幕的缩放比例
        panel.Activate();
        Native.SetForegroundWindow(panel.Handle);
        scheduler.Refresh(Trigger.Open);
    }

    private void UpdatePanel() => panel?.Show(scheduler.Rows, scheduler.IsLoaded, scheduler.IsRefreshing);

    // 菜单

    private ContextMenuStrip Menu()
    {
        var menu = new ContextMenuStrip();
        menu.Closed += (_, _) => Post(menu.Dispose);
        var items = menu.Items;
        if (update is { } version)
        {
            Add(items, L($"Download QuotaBar {version}…", $"下载 QuotaBar {version}…"), () => Process.Start(new ProcessStartInfo(UpdateChecker.ReleasePage(version)) { UseShellExecute = true })?.Dispose());
            items.Add(new ToolStripSeparator());
        }
        Add(items, L("Refresh Now", "立即刷新"), () => scheduler.Refresh(Trigger.Manual));
        items.Add(new ToolStripSeparator());

        var accounts = Submenu(items, L("Accounts", "账户"));
        foreach (var account in scheduler.AllAccounts)
        {
            var name = scheduler.Name(account);
            AccountMenu(Submenu(accounts.DropDownItems, Plain(account.Provider.Name() + (name == "" ? "" : " · " + name))).DropDownItems, account);
        }
        accounts.Enabled = accounts.HasDropDownItems;
        var adding = Submenu(items, L("Add Account", "添加账户"));
        foreach (var provider in ProviderInfo.All.Where(provider => provider.CanAddAccounts())) Add(adding.DropDownItems, provider.Name() + "…", () => AddAccount(provider));
        items.Add(new ToolStripSeparator());

        var connected = ClaudePlugin.IsInstalled;
        Add(items, connected ? L("Disconnect Claude Code Live Data…", "断开 Claude Code 实时数据…") : L("Connect Claude Code Live Data…", "连接 Claude Code 实时数据…"), () => TogglePlugin(connected));
        var startup = LoginItem.Enabled;
        Add(items, L("Launch at Login", "登录时启动"), () => LoginItem.Enabled = !startup, startup);
        Add(items, L("Check for Updates Automatically", "自动检查更新"), () =>
        {
            Settings.ChecksForUpdates = !Settings.ChecksForUpdates;
            Settings.Save();
            update = null;
            UpdateIcon();
            CheckForUpdate();
        }, Settings.ChecksForUpdates);
        var languages = Submenu(items, "Language / 语言");
        foreach (var language in Enum.GetValues<Language>()) Add(languages.DropDownItems, QuotaBar.Text.Name(language), () => SetLanguage(language), language == QuotaBar.Text.Current);
        items.Add(new ToolStripSeparator());
        Add(items, L("Quit QuotaBar", "退出 QuotaBar"), ExitThread);
        return menu;
    }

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
        QuotaBar.Text.Current = Settings.Language = language;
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
        if (account.Home == null && !saved) return;
        items.Add(new ToolStripSeparator());
        Add(items, L("Remove…", "移除…"), () =>
        {
            if (!Dialogs.Confirm(L("Remove this account?", "移除这个账户？"), L("This only deletes the sign-in saved by QuotaBar. Sign-ins elsewhere aren't affected.", "只会删除 QuotaBar 保存的这份登录，不影响其他位置的登录。"), L("Remove", "移除"))) return;
            Settings.Cursor.RemoveAll(login => saved && login.Id == account.Id);
            scheduler.SaveSettings();
            Task.Run(() => AccountSetup.Remove(account)).ContinueWith(_ => Post(() => scheduler.Refresh(Trigger.Timer)), TaskScheduler.Default);
        });
    }

    // 添加账户与 Claude 插件

    private void AddAccount(Provider provider)
    {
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
            ? L("This uninstalls the quotabar plugin from Claude Code. Claude quotas will then update only occasionally.", "将从 Claude Code 卸载 quotabar 插件。之后 Claude 额度只能不定时更新。")
            : L("This installs the quotabar plugin in Claude Code. It only writes your 5-hour and weekly usage percentages and reset times to this PC. It doesn't read conversations or change your status line. Takes effect in new sessions.", "将在 Claude Code 中安装 quotabar 插件。它只把 5 小时和每周的已用百分比、重置时间写到本机，不读取对话，也不改状态栏设置。新开的会话生效。");
        if (!Dialogs.Confirm(connected ? L("Disconnect Claude Code?", "断开 Claude Code？") : L("Connect Claude Code?", "连接 Claude Code？"), message, connected ? L("Disconnect", "断开") : L("Connect", "连接"))) return;
        Task.Run(() => connected ? ClaudePlugin.Uninstall() : ClaudePlugin.Install()).ContinueWith(task => Post(() =>
        {
            if (task.Result is { } problem) Dialogs.Tell(L("Couldn't finish", "操作没有完成"), problem);
        }), TaskScheduler.Default);
    }
}
