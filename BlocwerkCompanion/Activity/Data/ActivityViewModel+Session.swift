import Foundation

/// The live climbing session: start on a wall, end it.
extension ActivityViewModel {
    func loadWalls() async -> [MeWall]? {
        do {
            return try await service.walls()
        } catch {
            notice = ActivityError.message(for: error, doing: "load your walls")
            return nil
        }
    }

    func startSession(on wall: MeWall) async {
        do {
            _ = try await service.startSession(wallId: wall.id)
            await load()
        } catch {
            notice = ActivityError.message(for: error, doing: "start the session")
        }
    }

    func endSession() async {
        do {
            try await service.endSession()
            await load()
        } catch {
            notice = ActivityError.message(for: error, doing: "end the session")
        }
    }
}
