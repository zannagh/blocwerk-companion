import Foundation

/// The two reads of the wall as it was: a boulder's holds at an earlier generation, and the panels of that generation.
protocol GenerationReadService: Sendable {
    func then(_ wallId: UUID, boulderId: UUID) async throws -> BoulderThen
    func panels(_ wallId: UUID, generation: Int) async throws -> GenerationPanels
}
