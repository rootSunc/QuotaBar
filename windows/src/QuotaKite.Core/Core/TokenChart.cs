namespace QuotaKite;

/// A snapshot of the same local days for the bars, header and per-tool breakdown.
public sealed class TokenChart
{
    public const int Count = 14;
    public const float Gap = 5;
    public sealed record Day(string Date, IReadOnlyDictionary<Provider, Tokens> Amounts, Tokens Total);
    public Day[] Days { get; } = new Day[Count];

    public TokenChart(TokenStats stats, DateTimeOffset now)
    {
        for (var index = 0; index < Count; index++)
        {
            var date = TokenStats.Day(Count - 1 - index, now);
            var amounts = stats.Days.GetValueOrDefault(date) ?? [];
            var total = new Tokens();
            foreach (var tokens in amounts.Values) total += tokens;
            Days[index] = new Day(date, amounts, total);
        }
    }

    public static float Step(float width) => (width + Gap) / Count;

    /// Split each gap between its nearest bars. Even a zero-height day has a full hit area.
    public static int? IndexAt(float x, float width) => x >= 0 && x < width ? (int)((x + Gap / 2) / Step(width)) : null;
}
