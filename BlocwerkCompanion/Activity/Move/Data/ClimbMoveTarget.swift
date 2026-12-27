import Foundation

/// One of the reader's own climbs that "Change" was tapped on.
struct ClimbMoveTarget: Equatable, Identifiable, Sendable {
    let id: UUID
    let kind: ClimbKind
    let type: AscentType
    /// The grade of a climb by grade, as shown; nil for a tick on a boulder.
    var grade: String?

    /// "Change the day of this send", or "of the 6B climb".
    var buttonName: String {
        "Change the day of " + (grade.map { "the \($0) climb" } ?? "this \(type.rawValue.lowercased())")
    }

    var question: String {
        "When was this \(type.rawValue.lowercased())?"
    }
}
