import Foundation

/// The live climbing session: start on a wall, end it.
extension ActivityViewModel {
    /// The walls a session can start on; the sheet shows the failure itself.
    func loadWalls() async throws -> [MeWall] {
        try await service.walls()
    }

    /// Whether the session started; the sheet then opens its wall, as the web does.
    @discardableResult
    func startSession(on wall: MeWall) async -> Bool {
        do {
            _ = try await service.startSession(wallId: wall.id, clientRequestId: startRequestId)
            startRequestId = UUID()
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
            await load()
            return true
        } catch {
            notice = ActivityError.message(for: error, doing: "start the session")
            return false
        }
    }

    /// Ends whichever session is open. Only one a fresh read found open counts as closed here: the page's copy may be
    /// of a session ended elsewhere meanwhile.
    func endSession() async {
        do {
            let open = try await service.activeSession()
            try await service.endSession()
            if let open {
                HealthEndedSession(start: open.startedAt, end: .now).post()
            }
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
            await load()
        } catch {
            notice = ActivityError.message(for: error, doing: "end the session")
        }
    }
}
