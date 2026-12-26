import Foundation

/// A snapshot of the same local days for the bars, header and per-tool breakdown.
struct TokenChart {
    static let count = 14
    static let gap: CGFloat = 5

    struct Day {
        let date: String
        let amounts: [String: Tokens]
        let total: Tokens
    }

    let days: [Day]

    init(_ stats: TokenStats, now: Date) {
        days = (0..<Self.count).reversed().map { back in
            let date = TokenStats.day(back: back, now: now)
            let amounts = stats.days[date] ?? [:]
            return Day(date: date, amounts: amounts, total: amounts.values.reduce(Tokens(), +))
        }
    }

    static func step(_ width: CGFloat) -> CGFloat { (width + gap) / CGFloat(count) }

    /// Split each gap between its nearest bars. Even a zero-height day has a full hit area.
    static func index(at x: CGFloat, width: CGFloat) -> Int? {
        guard x >= 0, x < width else { return nil }
        return Int((x + gap / 2) / step(width))
    }
}
