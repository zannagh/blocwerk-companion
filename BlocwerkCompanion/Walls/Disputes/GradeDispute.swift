import Foundation

/// One disputed grade of a wall, as `grade-disputes` lists it.
struct GradeDispute: Decodable, Hashable, Sendable {
    let boulderId: UUID
    let lap: Int
    /// The Font grade an ascent counts as now; nil while that is still the set grade.
    var grade: String?
}
