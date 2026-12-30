import Foundation

/// An unanswered invitation to help run a gym, as its admins read it. Its link was shown only when it was made.
struct GymInvitation: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    /// `Admin` or `Moderator`.
    let role: String
    let createdAt: Date
    let expiresAt: Date

    var words: String { "Open invitation: \(role), until \(Self.until(expiresAt))" }

    /// "Dec 31, 10:15 AM".
    static func until(_ moment: Date) -> String {
        moment.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(Locale(identifier: "en_US")))
    }
}
