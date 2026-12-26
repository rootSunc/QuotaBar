using System.Drawing.Drawing2D;

namespace QuotaKite;

/// Show the app icon until there are quotas to display.
internal static class TrayIcon
{
    public static Bitmap Draw(TrayStatus status, Theme theme, int size)
    {
        var bitmap = new Bitmap(size, size);
        using var graphics = Graphics.FromImage(bitmap);
        graphics.SmoothingMode = SmoothingMode.AntiAlias;
        graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;
        var bars = status.Visible;
        if (bars.Count == 0 && Canvas.BrandIcon is { } logo)
        {
            graphics.InterpolationMode = InterpolationMode.HighQualityBicubic;
            graphics.DrawImage(logo, 0, 0, size, size);
        }
        else DrawBars(graphics, theme, bars, size);
        if (status.Update != null)
        {
            var dot = size * 0.44f;
            graphics.CompositingMode = CompositingMode.SourceCopy;
            using (var clear = new SolidBrush(Color.Transparent)) graphics.FillEllipse(clear, size - dot - size / 14f, -size / 14f, dot + size / 7f, dot + size / 7f);
            graphics.CompositingMode = CompositingMode.SourceOver;
            using var blue = new SolidBrush(Color.FromArgb(40, 150, 255));
            graphics.FillEllipse(blue, size - dot, 0, dot, dot);
        }
        return bitmap;
    }

    private static void DrawBars(Graphics graphics, Theme theme, IReadOnlyList<(Provider Provider, int Used)> bars, int size)
    {
        // Align small bars to whole pixels.
        var count = Math.Max(1, bars.Count);
        int gap = Math.Max(1, size / 12), width = Math.Clamp((size - gap * (count - 1)) / count, 2, Math.Max(3, size / 5)), left = (size - width * count - gap * (count - 1)) / 2;
        for (var i = 0; i < count; i++)
        {
            var used = i < bars.Count ? bars[i].Used : 0;
            var color = used >= 80 ? Theme.Tint(used) : theme.Dark ? Color.White : Color.FromArgb(32, 32, 34);
            var track = new RectangleF(left + i * (width + gap), 0, width, size);
            using var path = Shapes.Rounded(track, width / 3f);
            using (var back = new SolidBrush(Color.FromArgb(90, color))) graphics.FillPath(back, path);
            if (used <= 0) continue;
            var height = Math.Max(size / 8f, size * Math.Min(100, used) / 100f);
            graphics.SetClip(path);
            using (var fill = new SolidBrush(color)) graphics.FillRectangle(fill, track.X, size - height, width, height);
            graphics.ResetClip();
        }
    }

    public static Icon Create(TrayStatus status)
    {
        using var bitmap = Draw(status, Theme.Taskbar, SystemInformation.SmallIconSize.Width);
        var handle = bitmap.GetHicon();
        try { using var shared = Icon.FromHandle(handle); return (Icon)shared.Clone(); }
        finally { Native.DestroyIcon(handle); }
    }
}

internal static class Shapes
{
    public static GraphicsPath Rounded(RectangleF frame, float radius)
    {
        var path = new GraphicsPath();
        var side = Math.Min(radius * 2, Math.Min(frame.Width, frame.Height));
        if (side < 0.5f) { path.AddRectangle(frame); return path; }
        path.AddArc(frame.X, frame.Y, side, side, 180, 90);
        path.AddArc(frame.Right - side, frame.Y, side, side, 270, 90);
        path.AddArc(frame.Right - side, frame.Bottom - side, side, side, 0, 90);
        path.AddArc(frame.X, frame.Bottom - side, side, side, 90, 90);
        path.CloseFigure();
        return path;
    }
}
