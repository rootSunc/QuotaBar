namespace QuotaKite;

/// Tray popup that closes when it loses focus.
internal sealed class PanelForm : Form
{
    private readonly PanelView view = new();
    private readonly TokenView tokens = new();
    private readonly ToolTip tokenTip = new();
    private bool showsTokens;
    private readonly Point anchor;
    private readonly Action refresh, countTokens;
    private readonly Action<Control, Point> menu, add;
    private readonly System.Windows.Forms.Timer clock = new() { Interval = 30_000 };   // Update countdowns
    /// 弹出菜单时面板会失去焦点，这时不关闭
    [System.ComponentModel.DesignerSerializationVisibility(System.ComponentModel.DesignerSerializationVisibility.Hidden)]
    public bool KeepOpen { get; set; }

    public PanelForm(Point anchor, Action refresh, Action countTokens, Action<Control, Point> menu, Action<Control, Point> add)
    {
        (this.anchor, this.refresh, this.countTokens, this.menu, this.add) = (anchor, refresh, countTokens, menu, add);
        AutoScaleMode = AutoScaleMode.None;
        FormBorderStyle = FormBorderStyle.None;
        StartPosition = FormStartPosition.Manual;
        ShowInTaskbar = false;
        TopMost = true;
        KeyPreview = true;
        DoubleBuffered = true;
        ResizeRedraw = true;
        Text = "QuotaKite";
        Location = anchor;   // 先放到托盘所在的屏幕，才能得到那块屏幕的缩放比例
        clock.Tick += (_, _) => { if (showsTokens) countTokens(); Invalidate(); };
        clock.Start();
    }

    private float Zoom => DeviceDpi / 96f;

    protected override CreateParams CreateParams
    {
        get
        {
            var parameters = base.CreateParams;
            parameters.ClassStyle |= 0x20000;   // CS_DROPSHADOW
            parameters.ExStyle |= 0x80;         // WS_EX_TOOLWINDOW：不出现在 Alt+Tab 里
            return parameters;
        }
    }

    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        var round = 2;   // Windows 11 的圆角；Windows 10 会忽略
        Native.DwmSetWindowAttribute(Handle, 33, ref round, sizeof(int));
    }

    public void Show(Scheduler scheduler, TokenCounter counter)
    {
        (view.Rows, view.IsLoaded, view.IsRefreshing) = (scheduler.Rows, scheduler.IsLoaded, scheduler.IsRefreshing);
        (view.ShowsTokens, view.TokensToday) = (counter.IsEnabled, counter.Stats.Today(DateTimeOffset.UtcNow));
        (tokens.Stats, tokens.IsScanning) = (counter.Stats, counter.IsScanning);
        showsTokens &= counter.IsEnabled;
        Arrange();
    }

    /// 在额度和 Token 用量之间切换
    public void Switch(bool toTokens)
    {
        if (showsTokens == toTokens) return;
        (showsTokens, offset, view.Focused) = (toTokens, 0, null);
        Arrange();
        if (toTokens) countTokens();
    }

    private void Arrange()
    {
        if (showsTokens || !view.ShowsTokens) UpdateTokenTip(false);
        var area = Screen.FromPoint(anchor).WorkingArea;
        var gap = (int)(10 * Zoom);
        var size = new Size((int)(Canvas.Width * Zoom), (int)Math.Ceiling((showsTokens ? tokens.Height(DateTimeOffset.UtcNow) : view.Height) * Zoom));
        // 全部展开后可能比屏幕还高，超出的部分用滚轮看
        var height = Math.Min(size.Height, area.Height - gap * 2);
        limit = size.Height - height;
        offset = Math.Clamp(offset, 0, limit);
        var x = Math.Clamp(anchor.X - size.Width / 2, area.Left + gap, Math.Max(area.Left + gap, area.Right - size.Width - gap));
        // 任务栏在上方时从上往下展开，否则从下往上
        var y = anchor.Y < area.Top + area.Height / 2 ? area.Top + gap : area.Bottom - height - gap;
        Bounds = new Rectangle(x, y, size.Width, height);
        AccessibleName = "QuotaKite";
        AccessibleDescription = showsTokens ? tokens.Description(DateTimeOffset.UtcNow) : string.Join("; ", view.Rows.Select(row => $"{row.Account.Provider.Name()} {row.Name}: " + string.Join(", ", row.Windows.Select(window =>
            window.Current(DateTimeOffset.UtcNow) is { } used ? $"{window.Label} {Format.Round(used)}%" : window.UnlimitedText).DefaultIfEmpty(row.Error?.Text ?? L("No data", "无数据")))));
        Invalidate();
    }
    private int offset, limit;

    protected override void OnPaint(PaintEventArgs e)
    {
        var theme = Theme.Apps;
        e.Graphics.TranslateTransform(0, -offset);
        if (showsTokens) tokens.Draw(e.Graphics, theme, Zoom, DateTimeOffset.UtcNow); else view.Draw(e.Graphics, theme, Zoom, DateTimeOffset.UtcNow);
        e.Graphics.ResetTransform();
        using var pen = new Pen(theme.Border);
        if (Environment.OSVersion.Version.Build < 22000) e.Graphics.DrawRectangle(pen, 0, 0, Width - 1, Height - 1);   // Windows 11 自己画边框
    }

    private PointF ToView(Point point) => new(point.X / Zoom, (point.Y + offset) / Zoom);

    protected override void OnMouseDown(MouseEventArgs e)
    {
        base.OnMouseDown(e);
        UpdateTokenTip(false);
        var point = ToView(e.Location);
        if (e.Button == MouseButtons.Right) menu(this, e.Location);
        else if (e.Button != MouseButtons.Left) return;
        else if (Canvas.MenuButton.Contains(point)) OpenMenu();
        else if (showsTokens) { if (TokenView.BackButton.Contains(point)) Switch(false); }
        else if (view.ShowsTokens && PanelView.TokensButton.Contains(point)) Switch(true);
        else if (view.IsEmpty && PanelView.AddButton.Contains(point)) OpenAdd();
        else if (PanelView.RefreshButton.Contains(point)) refresh();
        else if (view.ProductAt(point) is { } provider) { view.Toggle(provider); Arrange(); }
    }
    private void OpenMenu() => menu(this, new Point((int)(Canvas.MenuButton.X * Zoom), (int)(Canvas.MenuButton.Bottom * Zoom) - offset));
    private void OpenAdd() => add(this, new Point((int)(PanelView.AddButton.X * Zoom), (int)(PanelView.AddButton.Bottom * Zoom) - offset));

    protected override void OnMouseMove(MouseEventArgs e)
    {
        base.OnMouseMove(e);
        var point = ToView(e.Location);
        var provider = showsTokens ? null : view.ProductAt(point);
        var onTokens = !showsTokens && view.ShowsTokens && PanelView.TokensButton.Contains(point);
        UpdateTokenTip(onTokens);
        var onButton = onTokens || Canvas.MenuButton.Contains(point) || (showsTokens ? TokenView.BackButton.Contains(point)
            : PanelView.RefreshButton.Contains(point) || (view.IsEmpty && PanelView.AddButton.Contains(point)));
        Cursor = provider != null || onButton ? Cursors.Hand : Cursors.Default;
        Focus(provider);
    }
    private void UpdateTokenTip(bool visible)
    {
        var label = visible ? L("View token usage", "查看 Token 用量") : string.Empty;
        if (tokenTip.GetToolTip(this) != label) tokenTip.SetToolTip(this, label);
    }
    protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); UpdateTokenTip(false); Focus(null); }
    private void Focus(Provider? provider) { if (view.Focused != provider) { view.Focused = provider; Invalidate(); } }

    protected override void OnMouseWheel(MouseEventArgs e)
    {
        base.OnMouseWheel(e);
        UpdateTokenTip(false);
        offset = Math.Clamp(offset - e.Delta / 2, 0, limit);
        Invalidate();
    }

    protected override bool ProcessCmdKey(ref Message message, Keys keys)
    {
        List<Provider> providers = showsTokens ? [] : view.Sections.Select(section => section.Provider).ToList();
        var index = view.Focused is { } focused ? providers.IndexOf(focused) : -1;
        switch (keys)
        {
            case Keys.Escape: Close(); return true;
            case Keys.F5: refresh(); return true;
            case Keys.Back or Keys.Left when showsTokens: Switch(false); return true;
            case Keys.T or Keys.Right when !showsTokens && view.ShowsTokens: Switch(true); return true;
            case Keys.Enter or Keys.Space when !showsTokens && view.IsEmpty: OpenAdd(); return true;
            case Keys.Apps or (Keys.Shift | Keys.F10): OpenMenu(); return true;
            case Keys.Down or Keys.Tab when providers.Count > 0: Focus(providers[(index + 1) % providers.Count]); return true;
            case Keys.Up or (Keys.Shift | Keys.Tab) when providers.Count > 0: Focus(providers[index <= 0 ? ^1 : index - 1]); return true;
            case Keys.Enter or Keys.Space when index >= 0: view.Toggle(providers[index]); Arrange(); return true;
        }
        return base.ProcessCmdKey(ref message, keys);
    }

    protected override void OnDpiChanged(DpiChangedEventArgs e) { base.OnDpiChanged(e); BeginInvoke(Arrange); }
    protected override void OnDeactivate(EventArgs e) { base.OnDeactivate(e); if (!KeepOpen) Close(); }
    protected override void Dispose(bool disposing) { if (disposing) { clock.Dispose(); tokenTip.Dispose(); } base.Dispose(disposing); }
}
