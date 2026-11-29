import Foundation

/// The live climbing session: start on a wall, end it.
extension ActivityViewModel {
    /// The walls a session can start on; the sheet shows the failure itself.
    func loadWalls() async throws -> [MeWall] {
        try await service.walls()
    }

    func startSession(on wall: MeWall) async {
        do {
            _ = try await service.startSession(wallId: wall.id, clientRequestId: startRequestId)
            startRequestId = UUID()
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
            await load()
        } catch {
            notice = ActivityError.message(for: error, doing: "start the session")
        }
    }

    func endSession() async {
        do {
            try await service.endSession()
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
            await load()
        } catch {
            notice = ActivityError.message(for: error, doing: "end the session")
        }
    }
}
