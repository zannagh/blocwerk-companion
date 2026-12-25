import Foundation

/// A queued change the instance refused for good and that was dropped: what it was, why, and when, kept until the
/// reader dismisses it (the sync pill's panel lists them).
struct QueuedRefusal: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    let wallId: UUID
    let boulderId: UUID
    /// What the change was: "Ascent", "Rating", "Comment", …
    let kind: String
    let message: String
    var at = Date.now

    init(_ mark: QueuedMark, message: String, at: Date) {
        wallId = mark.wallId
        boulderId = mark.boulderId
        kind = Self.kind(of: mark.action)
        self.message = message
        self.at = at
    }

    /// The kind of a refused comment, which the boulder's comments show where it was written.
    static let commentKind = "Comment"

    /// The reader's scale is not known here: both, as "6B (V4-)".
    private static func bothScales(_ grade: String) -> String {
        "\(GradeScale.label(grade, usesFont: true)) (\(GradeScale.label(grade, usesFont: false)))"
    }

    static func kind(of action: MarkAction) -> String {
        switch action {
        case .logAttempt: "Ascent"
        case .setRating: "Rating"
        case .setFavorite: "Favourite"
        case .setProject: "Project"
        case .addComment: commentKind
        case .deleteAttempt: "Removing an ascent"
        case .deleteComment: "Removing a comment"
        case .createBoulder: "New boulder"
        case .reviseBoulder: "Boulder change"
        case .logGrade(let grade, let type, _, _, _, _): "\(bothScales(grade)) · \(type.rawValue)"
        }
    }
}
