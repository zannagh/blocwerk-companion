import Foundation

/// The reads a revise needs beyond the documents: the lineage pre-selection and the boulders' setters.
protocol SetterReadService: Sendable {
    func prefill(_ wallId: UUID, boulderId: UUID) async throws -> RevisePrefill
    func meta(_ wallId: UUID) async throws -> [BoulderMeta]
}
