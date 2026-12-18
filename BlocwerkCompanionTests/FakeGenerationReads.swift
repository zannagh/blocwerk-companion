import Foundation
@testable import Blocwerk

/// Generation reads answered from memory, counting what was asked.
final class FakeGenerationReads: GenerationReadService, @unchecked Sendable {
    var thenAnswer: BoulderThen?
    var panelsAnswer: [WallDocumentPanel]?
    private(set) var thenReads = 0
    private(set) var panelReads: [Int] = []

    init(then: BoulderThen? = nil, panels: [WallDocumentPanel]? = nil) {
        thenAnswer = then
        panelsAnswer = panels
    }

    func then(_ wallId: UUID, boulderId: UUID) async throws -> BoulderThen {
        thenReads += 1
        guard let thenAnswer else {
            throw APIError.status(404)
        }
        return thenAnswer
    }

    func panels(_ wallId: UUID, generation: Int) async throws -> GenerationPanels {
        panelReads.append(generation)
        guard let panelsAnswer else {
            throw APIError.status(404)
        }
        return GenerationPanels(generation: generation, panels: panelsAnswer)
    }
}
