import Foundation

/// A climb logged by its grade alone, as the instance saved it. The grade is always Font.
struct GradeClimb: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let grade: String
    let type: AscentType
}
