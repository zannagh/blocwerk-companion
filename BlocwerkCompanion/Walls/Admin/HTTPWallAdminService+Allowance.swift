import Foundation

extension HTTPWallAdminService {
    /// Nil from an instance without the route.
    func allowance() async throws -> WallAllowance? {
        do {
            return try await call("GET", "/api/v1/walls/allowance")
        } catch WallAdminError.notAvailable {
            return nil
        }
    }

    func askForWall(reason: String) async throws {
        try await send("POST", "/api/v1/walls/requests", body: try JSONEncoder().encode(["reason": reason]))
    }
}
