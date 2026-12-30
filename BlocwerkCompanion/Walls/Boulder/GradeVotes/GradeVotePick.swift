import Foundation

/// What a vote says: a Font or V grade, or one of the gym's own.
enum GradeVotePick: Hashable, Sendable {
    case grade(String)
    case level(UUID)
}
