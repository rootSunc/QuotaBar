namespace QuotaKite;

internal static class Dialogs
{
    private static TaskDialogPage Page(string title, string message) => new() { Caption = "QuotaKite", Heading = title, Text = message, AllowCancel = true, SizeToContent = true };

    public static void Tell(string title, string message)
    {
        var page = Page(title, message);
        page.Buttons.Add(new TaskDialogButton(L("OK", "好")));
        TaskDialog.ShowDialog(page);
    }

    public static bool Confirm(string title, string message, string action)
    {
        var page = Page(title, message);
        var accept = new TaskDialogButton(action);
        page.Buttons.Add(accept);
        page.Buttons.Add(new TaskDialogButton(L("Cancel", "取消")));
        return TaskDialog.ShowDialog(page) == accept;
    }

    /// 输入一行文字；取消时返回 null
    public static string? Ask(string title, string message, string value, bool secret = false)
    {
        using var form = new Form { Text = title, FormBorderStyle = FormBorderStyle.FixedDialog, MinimizeBox = false, MaximizeBox = false, StartPosition = FormStartPosition.CenterScreen, TopMost = true, AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, Padding = new(12), AutoScaleMode = AutoScaleMode.Dpi };
        var layout = new FlowLayoutPanel { FlowDirection = FlowDirection.TopDown, AutoSize = true, WrapContents = false, Dock = DockStyle.Fill };
        var field = new TextBox { Text = value, Width = form.LogicalToDeviceUnits(300), AccessibleName = title, UseSystemPasswordChar = secret };
        var buttons = new FlowLayoutPanel { FlowDirection = FlowDirection.RightToLeft, AutoSize = true, Anchor = AnchorStyles.Right, Margin = new(0, 10, 0, 0) };
        var cancel = new Button { Text = L("Cancel", "取消"), DialogResult = DialogResult.Cancel, AutoSize = true };
        var accept = new Button { Text = L("OK", "好"), DialogResult = DialogResult.OK, AutoSize = true };
        buttons.Controls.AddRange([cancel, accept]);
        layout.Controls.AddRange([new Label { Text = message, AutoSize = true, MaximumSize = new(form.LogicalToDeviceUnits(360), 0) }, field, buttons]);
        form.Controls.Add(layout);
        (form.AcceptButton, form.CancelButton) = (accept, cancel);
        form.Shown += (_, _) => { form.Activate(); field.Focus(); };
        return form.ShowDialog() == DialogResult.OK ? field.Text.Trim() : null;
    }
}
