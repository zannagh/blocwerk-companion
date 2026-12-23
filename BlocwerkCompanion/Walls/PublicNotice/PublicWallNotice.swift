import Foundation

/// `GET /api/v1/me/public-wall-notice`: visitors can read what a member of a public wall writes. The words are the
/// website's.
struct PublicWallNotice: Decodable, Equatable, Sendable {
    /// The names of the public walls it is about.
    let walls: [String]
    /// The person shares their own name.
    let sharesInfo: Bool
    /// Their answer is "Nothing".
    let leftOut: Bool
    /// From when on visitors read their comments; nil: from when they close this.
    let commentsSince: Date?
    /// When the instance read this. Kept as it was sent, and sent back unchanged.
    let asOf: String

    var title: String {
        let names = walls.count > 1
            ? "\(walls.dropLast().joined(separator: ", ")) & \(walls[walls.count - 1])" : walls.first ?? ""
        return "\(names) \(walls.count == 1 ? "is" : "are") open to visitors"
    }

    var text: String {
        if sharesInfo {
            return "Visitors see your name, your comments (also old ones, and those you wrote before the wall was public), your "
                + "videos, boulders you set and climbs you logged, because your answer for public walls is \"My name\". "
                + "On a home wall, the owner can also show them the leaderboard, with your name, hardest send and score."
        }
        if leftOut {
            return "Your answer for public walls is \"Nothing\", so visitors see none of your comments, nothing you did, no "
                + "scores of yours and \"a setter\" on your boulders."
        }
        let comments = commentsSince.map { "the comments you wrote there since \(Self.day($0))" }
            ?? "the comments you write there from now on"
        return "Visitors can read \(comments), and see boulders you set and climbs you logged. They see a made-up name instead "
            + "of yours. On a home wall, the owner can also show them the leaderboard, with your hardest send and score under a "
            + "made-up name."
    }

    /// "5 March 2026", the day in UTC, as the website writes it.
    private static func day(_ date: Date) -> String {
        date.formatted(Date.VerbatimFormatStyle(
            format: "\(day: .defaultDigits) \(month: .wide) \(year: .defaultDigits)",
            locale: Locale(identifier: "en_US_POSIX"), timeZone: .gmt, calendar: Calendar(identifier: .gregorian)))
    }
}
