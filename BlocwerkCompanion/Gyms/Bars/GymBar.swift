import Foundation

/// Somebody barred from a gym's sections, as its admins read it. It holds no account.
struct GymBar: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    /// Only of somebody who shows their name in gyms.
    let name: String?
    /// What it was set for, see `ReportKind`; nil when that is not known.
    let fromKind: String?
    let since: Date

    var who: String { name ?? "Somebody who doesn't show their name" }

    /// "since Dec 29, 2026, for a comment".
    var sinceWords: String {
        let because = switch fromKind.flatMap(ReportKind.init(rawValue:)) {
        case .comment: ", for a comment"
        case .betaVideo: ", for a video"
        case .boulder: ", for a boulder"
        default: ""
        }
        return "since \(RelativeTime.date(since))\(because)"
    }
}
