namespace QuotaKite.Tests;

public sealed class PanelDetailTests
{
    private static readonly DateTimeOffset Now = new(new DateTime(2026, 12, 31, 22, 30, 15, DateTimeKind.Local));

    [Fact]
    public void ResetInLocalTimeAcrossNewYear()
    {
        var saved = Text.Current;
        try
        {
            var reset = Now.AddHours(25).AddMinutes(7);
            var window = new Window(Kind.Weekly, 67, reset.ToUniversalTime());
            Text.Current = Language.En;
            Assert.Equal("1/1 23:37", Format.ResetTime(window, Now));
            Assert.Equal("Weekly · Resets at 2027-01-01 23:37:15 (1d 1h 7m left)", Format.ResetDetail(window, Now));
            Assert.Equal("1m", Format.ResetText(window, reset.AddSeconds(-60)));
            Assert.Equal("<1m", Format.ResetText(window, reset.AddSeconds(-59)));
            Assert.Null(Format.ResetDetail(window, reset));
            Assert.Equal("Refresh due", Format.ResetText(window, reset));
            Text.Current = Language.Zh;
            Assert.Equal("每周 · 2027-01-01 23:37:15 重置（剩余 1 天 1 时 7 分）", Format.ResetDetail(window, Now));
            Assert.Equal("<1 分", Format.ResetText(window, reset.AddSeconds(-1)));
            Assert.Equal("待刷新", Format.ResetText(window, reset));
        }
        finally { Text.Current = saved; }
    }

    [Fact]
    public void NoClockForUnknownUnlimitedOrUnstartedQuota()
    {
        var later = Now.AddHours(5);
        Window[] windows = [new(Kind.FiveHour, 25), new(Kind.FiveHour, null, later), new(Kind.FiveHour, 0, later)];
        foreach (var window in windows)
        {
            Assert.Null(Format.ResetTime(window, Now));
            Assert.Null(Format.ResetDetail(window, Now));
        }
    }

    [Fact]
    public void ChartUsesTheSelectedLocalDay()
    {
        var stats = new TokenStats();
        stats.Days["2026-12-18"] = new() { [Provider.Claude] = new(4, 5) };
        stats.Days["2026-12-30"] = new() { [Provider.Claude] = new(12, 30), [Provider.Codex] = new(8, 6) };
        stats.Days["2026-12-31"] = new() { [Provider.Codex] = new() };
        var days = new TokenChart(stats, Now.ToUniversalTime()).Days;
        Assert.Equal(14, days.Length);
        Assert.Equal("2026-12-18", days[0].Date);
        Assert.Equal(9, days[0].Total.All);
        Assert.Empty(days[1].Amounts);
        Assert.Equal(new Tokens(20, 36), days[12].Total);
        Assert.Equal(14, days[12].Amounts[Provider.Codex].All);
        Assert.Equal("2026-12-31", days[13].Date);
        Assert.Equal(new Tokens(), days[13].Amounts[Provider.Codex]);
        Assert.False(days[13].Amounts.ContainsKey(Provider.Claude));
    }

    [Fact]
    public void ChartHitAreasIncludeTheNearestHalfGap()
    {
        foreach (var width in new[] { 328f, 340f })
        {
            var step = TokenChart.Step(width);
            Assert.Null(TokenChart.IndexAt(-1, width));
            Assert.Equal(0, TokenChart.IndexAt(0, width));
            Assert.Equal(0, TokenChart.IndexAt(step - 3, width));
            Assert.Equal(1, TokenChart.IndexAt(step - 2, width));
            Assert.Equal(13, TokenChart.IndexAt(width - 0.1f, width));
            Assert.Null(TokenChart.IndexAt(width, width));
        }
    }
}
