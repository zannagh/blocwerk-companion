import Foundation

/// A sample update to undo for screenshots (`-bwWallFixtures YES`); gone once it was undone.
actor FixtureUpdateUndoService: UpdateUndoService {
    static let shared = FixtureUpdateUndoService()

    private var current: UpdateUndoOffer? = UpdateUndoOffer(
        recordId: UUID(), version: "1", appliedAt: .now.addingTimeInterval(-86_400), until: .now.addingTimeInterval(86_400 * 6),
        panels: 2, bouldersKept: ["Blue Monday"], bouldersEdited: ["Left Turn", "Slow Hands"], holdsLeft: ["Hold 12"], holdsBack: [],
        linksLost: 1, model: "earlier")

    func state(wallId: UUID) async throws -> UpdateUndoState? {
        UpdateUndoState(offer: current, blocked: nil)
    }

    func undo(wallId: UUID, _ offer: UpdateUndoOffer) async throws {
        current = nil
    }
}
