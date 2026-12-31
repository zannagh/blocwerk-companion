import Foundation

/// A request for one more wall of one's own, and the answer to it.
struct WallMoreRequest: Decodable, Equatable, Sendable {
    /// The instance takes a reason up to this long.
    static let reasonLimit = 300

    let id: UUID
    let reason: String
    /// `Pending`, `Approved` or `Declined`.
    let status: String
    /// Why it was declined.
    let answer: String?

    var isPending: Bool { status == "Pending" }

    var declinedWords: String? {
        guard status == "Declined" else {
            return nil
        }
        guard let answer, !answer.isEmpty else {
            return "Your last request was declined."
        }
        return "Your last request was declined: \(answer)"
    }
}
