namespace QuotaKite;

/// Tray popup that closes when it loses focus.
internal sealed class PanelForm : Form
{
    private readonly PanelView view = new();
    private readonly TokenView tokens = new();
    private readonly ToolTip toolTip = new();
    private bool showsTokens;
    private readonly Point anchor;
    private readonly Action refresh, countTokens;
    private readonly Action<Control, Point> menu, add;
    private readonly System.Windows.Forms.Timer clock = new() { Interval = 30_000 };   // Update countdowns
    /// Keep the panel open when a popup menu takes focus.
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
        Location = anchor;   // Pick up the scale factor of the screen containing the tray.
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
            parameters.ExStyle |= 0x80;         // WS_EX_TOOLWINDOW keeps the popup out of Alt+Tab.
            return parameters;
        }
    }

    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        var round = 2;   // Rounded corners on Windows 11. Ignored on Windows 10.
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

    /// Switch between quota and token views.
    public void Switch(bool toTokens)
    {
        if (showsTokens == toTokens) return;
        (showsTokens, offset, view.Focused) = (toTokens, 0, null);
        tokens.Hover(null);
        Arrange();
        if (toTokens) countTokens();
    }

    private void Arrange()
    {
        UpdateToolTip();
        var area = Screen.FromPoint(anchor).WorkingArea;
        var gap = (int)(10 * Zoom);
        var size = new Size((int)(Canvas.Width * Zoom), (int)Math.Ceiling((showsTokens ? tokens.Height(DateTimeOffset.UtcNow) : view.Height) * Zoom));
        // Allow scrolling if expanded rows exceed the available height.
        var height = Math.Min(size.Height, area.Height - gap * 2);
        limit = size.Height - height;
        offset = Math.Clamp(offset, 0, limit);
        var x = Math.Clamp(anchor.X - size.Width / 2, area.Left + gap, Math.Max(area.Left + gap, area.Right - size.Width - gap));
        // Grow away from the taskbar.
        var y = anchor.Y < area.Top + area.Height / 2 ? area.Top + gap : area.Bottom - height - gap;
        Bounds = new Rectangle(x, y, size.Width, height);
        AccessibleName = "QuotaKite";
        var now = DateTimeOffset.UtcNow;
        AccessibleDescription = showsTokens ? tokens.Description(now) : string.Join("; ", view.Rows.Select(row => $"{row.Account.Provider.Name()} {row.Name}: " + string.Join(", ", row.Windows.Select(window =>
            window.Current(now) is { } used ? $"{Format.Round(used)}%, " + (Format.ResetDetail(window, now) ?? window.Label + " " + Format.ResetText(window, now)) : window.UnlimitedText).DefaultIfEmpty(row.Error?.Text ?? L("No data", "无数据")))));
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
        UpdateToolTip();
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
        if (showsTokens && tokens.Hover(point)) Invalidate();
        UpdateToolTip(onTokens ? L("View token usage", "查看 Token 用量")
            : !showsTokens && view.ResetAt(point) is { } window ? Format.ResetDetail(window, DateTimeOffset.UtcNow) ?? "" : "");
        var onButton = onTokens || Canvas.MenuButton.Contains(point) || (showsTokens ? TokenView.BackButton.Contains(point)
            : PanelView.RefreshButton.Contains(point) || (view.IsEmpty && PanelView.AddButton.Contains(point)));
        Cursor = provider != null || onButton ? Cursors.Hand : Cursors.Default;
        Focus(provider);
    }
    private void UpdateToolTip(string label = "")
    {
        if (toolTip.GetToolTip(this) != label) toolTip.SetToolTip(this, label);
    }
    protected override void OnMouseLeave(EventArgs e)
    {
        base.OnMouseLeave(e);
        UpdateToolTip();
        if (tokens.Hover(null)) Invalidate();
        Focus(null);
    }
    private void Focus(Provider? provider) { if (view.Focused != provider) { view.Focused = provider; Invalidate(); } }

    protected override void OnMouseWheel(MouseEventArgs e)
    {
        base.OnMouseWheel(e);
        UpdateToolTip();
        offset = Math.Clamp(offset - e.Delta / 2, 0, limit);
        if (showsTokens) tokens.Hover(ToView(e.Location));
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
    protected override void Dispose(bool disposing) { if (disposing) { clock.Dispose(); toolTip.Dispose(); } base.Dispose(disposing); }
}
