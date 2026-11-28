import Foundation

/// Everyone's goes on a boulder, newest first (`GET /api/v1/walls/{w}/boulders/{b}/attempts`), the last answer
/// kept for offline. A refusal (an older server, a wall the reader is not a member of) is "cannot say".
extension HTTPWallDataSource: BoulderLogSource {
    func boulderLog(wallId: UUID, boulderId: UUID) async -> [BoulderLogEntry]? {
        let path = "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))/attempts"
        let key = "log-\(WallPaths.id(boulderId)).json"
        let data: Data
        do {
            data = try await client.send(path, method: "GET")
            store.save(data, for: key)
        } catch is URLError {
            guard let saved = store.data(for: key) else {
                return nil
            }
            data = saved
        } catch {
            return nil
        }
        return try? DocumentDecoder.decode([BoulderLogEntry].self, from: data)
    }
}
