import Foundation

/// The wall's "3D runners" card over `/api/v1/walls/{w}/runners` and `/api/v1/runners/{r}`. No route creates a runner.
extension HTTPWallAdminService {
    static func runnerPath(_ runnerId: UUID, _ rest: String = "") -> String {
        "/api/v1/runners/\(WallPaths.id(runnerId))\(rest)"
    }

    func runners(_ wallId: UUID) async throws -> WallRunners {
        try await call("GET", wall(wallId, "runners"))
    }

    func setRunnerApproval(_ wallId: UUID, runnerId: UUID, approved: Bool) async throws {
        try await send("PUT", wall(wallId, "runners/\(WallPaths.id(runnerId))/approval"), body: JSONEncoder().encode(RunnerFlag(value: approved)))
    }

    func revokeRunner(_ runnerId: UUID) async throws {
        try await send("DELETE", Self.runnerPath(runnerId))
    }

    func runnerWalls(_ runnerId: UUID) async throws -> [RunnerWallChoice] {
        try await call("GET", Self.runnerPath(runnerId, "/walls"))
    }

    func setRunnerServes(_ runnerId: UUID, wallId: UUID, serves: Bool) async throws -> [RunnerWallChoice] {
        try await call("PUT", Self.runnerPath(runnerId, "/walls/\(WallPaths.id(wallId))"), body: RunnerFlag(value: serves))
    }
}
