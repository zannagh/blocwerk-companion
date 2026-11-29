import Foundation

/// An open proposal to change a boulder's grade.
struct GradeProposal: Codable, Hashable, Sendable {
    let id: UUID
    let proposedGrade: String
    let proposedByUserId: UUID?
    let proposedByName: String
    let createdAt: Date
}
