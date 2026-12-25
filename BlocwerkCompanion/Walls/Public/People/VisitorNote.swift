import Foundation

/// The lines that tell a visitor what they are looking at, word for word the website's (`GuestNote`).
enum VisitorNote {
    static let madeUpNames = "People who don't share their info appear under a made-up name, a new one on every visit, or not "
        + "at all if they chose that."
    static let members = "Members who don't share their info aren't listed."
    static let scores = "Climbs count from the next day on. People who don't share their info appear under a made-up name, or "
        + "not at all if they chose that."
    static let leaderboard = "Only members of this wall can see the leaderboard."

    /// "24 Dec 2026".
    static func day(_ day: CalendarDay) -> String {
        ActivityFormat.formatted(day.date, "d MMM yyyy", in: .gmt)
    }
}
