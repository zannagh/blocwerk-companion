import Foundation

/// A month name over the grid column where the month starts.
struct MonthLabel: Equatable, Hashable, Sendable {
    let month: Int
    let column: Int

    var name: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.shortMonthSymbols[month - 1]
    }
}
