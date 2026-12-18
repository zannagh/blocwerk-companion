import Foundation
@testable import Blocwerk

/// Generation reads answered from memory, counting what was asked.
final class FakeGenerationReads: GenerationReadService, @unchecked Sendable {
    var thenAnswer: BoulderThen?
    var panelsAnswer: [WallDocumentPanel]?
    /// Runs inside the panels read, before it answers (a test cancels the read in flight here).
    var duringPanels: (@Sendable () -> Void)?
    /// What the panels read throws, in place of an answer.
    var panelsError: (any Error)?
    /// What the then read throws, in place of an answer.
    var thenError: (any Error)?
    private(set) var thenReads = 0
    private(set) var panelReads: [Int] = []

    init(then: BoulderThen? = nil, panels: [WallDocumentPanel]? = nil) {
        thenAnswer = then
        panelsAnswer = panels
    }

    func then(_ wallId: UUID, boulderId: UUID) async throws -> BoulderThen {
        thenReads += 1
        if let thenError {
            throw thenError
        }
        guard let thenAnswer else {
            throw APIError.status(404)
        }
        return thenAnswer
    }

    func panels(_ wallId: UUID, generation: Int) async throws -> GenerationPanels {
        panelReads.append(generation)
        duringPanels?()
        if let panelsError {
            throw panelsError
        }
        guard let panelsAnswer else {
            throw APIError.status(404)
        }
        return GenerationPanels(generation: generation, panels: panelsAnswer)
    }
}
