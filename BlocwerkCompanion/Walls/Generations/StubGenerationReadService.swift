import Foundation

/// The reads over the fixtures, which carry one generation only: answered as an instance without the routes. With
/// `-bwThenSample YES` every boulder has an older state made from today's wall: its holds without the last one (so
/// one counts as missing), on today's panels.
struct StubGenerationReadService: GenerationReadService {
    let source: any WallDataSource

    func then(_ wallId: UUID, boulderId: UUID) async throws -> BoulderThen {
        let wall = try await sample(wallId)
        let boulder = wall.visibleBoulders.first { $0.id == boulderId }
        let used = (boulder?.holds ?? []).dropLast()
        let ids = Set(used.map(\.holdId))
        let holds = (wall.holds?.holds ?? []).filter { ids.contains($0.id) }
        return BoulderThen(
            generation: max(wall.wall.generation - 1, 0), holds: holds,
            boulderHolds: used.filter { hold in holds.contains { $0.id == hold.holdId } },
            missingHolds: (boulder?.holds.count ?? 0) - holds.count)
    }

    func panels(_ wallId: UUID, generation: Int) async throws -> GenerationPanels {
        GenerationPanels(generation: generation, panels: try await sample(wallId).wall.panels)
    }

    private func sample(_ wallId: UUID) async throws -> WallData {
        guard DebugLaunch.thenSample else {
            throw APIError.status(404)
        }
        return try await source.wall(wallId)
    }
}
