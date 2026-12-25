import Foundation

/// The web boulder page's buttons: publish a draft, archive or restore a historic boulder, grade proposals, and the
/// style and hold-type chips.
protocol BoulderActionService: Sendable {
    func publish(_ wallId: UUID, boulderId: UUID) async throws
    /// "Confirm, it still works": clears the review mark, the holds stay.
    func confirmReview(_ wallId: UUID, boulderId: UUID) async throws
    func setArchived(_ wallId: UUID, boulderId: UUID, archived: Bool) async throws
    func proposal(_ wallId: UUID, boulderId: UUID) async throws -> GradeProposalState
    func propose(_ wallId: UUID, boulderId: UUID, grade: String, requestId: UUID) async throws -> GradeProposalState
    func accept(_ wallId: UUID, boulderId: UUID, proposal: GradeProposal) async throws -> GradeProposalState
    func reject(_ wallId: UUID, boulderId: UUID, proposalId: UUID) async throws -> GradeProposalState
    /// Sets the styles (flags, with every flag the app knows) or the hold types (keys, with every flag the app knows; no keys
    /// lets the holds decide); nil leaves one as it is.
    func setTags(_ wallId: UUID, boulderId: UUID, styles: BoulderStyleChange?, holdTypes: BoulderHoldTypeChange?) async throws
}
