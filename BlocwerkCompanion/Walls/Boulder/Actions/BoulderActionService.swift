import Foundation

/// The web boulder page's buttons: publish a draft, archive or restore a historic boulder, and grade proposals.
protocol BoulderActionService: Sendable {
    func publish(_ wallId: UUID, boulderId: UUID) async throws
    func setArchived(_ wallId: UUID, boulderId: UUID, archived: Bool) async throws
    func proposal(_ wallId: UUID, boulderId: UUID) async throws -> GradeProposalState
    func propose(_ wallId: UUID, boulderId: UUID, grade: String, requestId: UUID) async throws -> GradeProposalState
    func accept(_ wallId: UUID, boulderId: UUID, proposal: GradeProposal) async throws -> GradeProposalState
    func reject(_ wallId: UUID, boulderId: UUID, proposalId: UUID) async throws -> GradeProposalState
}
