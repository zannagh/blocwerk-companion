import Foundation
import Observation

/// The "3D runners" card: loads it, and each change reloads it (the web card's own order). A refusal is shown as the
/// instance worded it.
@MainActor
@Observable
final class WallRunnersModel {
    let wallId: UUID
    private(set) var card: WallRunners?
    private(set) var failure: String?
    private(set) var isBusy = false
    /// The walls a runner of the reader's serves, while that list is open.
    private(set) var walls: [UUID: [RunnerWallChoice]] = [:]
    /// The runner whose revoke waits for "Really revoke".
    var confirmsRevoke: UUID?

    init(wallId: UUID) {
        self.wallId = wallId
    }

    func load(_ service: (any WallAdminService)?) async {
        guard let service else {
            failure = WallAdminError.notAvailable.errorDescription
            return
        }
        do {
            card = try await service.runners(wallId)
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = Self.message(for: error)
        }
    }

    func setApproval(_ service: (any WallAdminService)?, runner: RunnerInfo, approved: Bool) async {
        await run(service) { try await $0.setRunnerApproval(self.wallId, runnerId: runner.id, approved: approved) }
    }

    func revoke(_ service: (any WallAdminService)?, runner: RunnerInfo) async {
        confirmsRevoke = nil
        await run(service) { try await $0.revokeRunner(runner.id) }
    }

    /// Opens or closes the list of walls a runner serves.
    func toggleWalls(_ service: (any WallAdminService)?, runner: RunnerInfo) async {
        if walls[runner.id] != nil {
            walls[runner.id] = nil
            return
        }
        await run(service, reload: false) { self.walls[runner.id] = try await $0.runnerWalls(runner.id) }
    }

    func setServes(_ service: (any WallAdminService)?, runner: RunnerInfo, wallId: UUID, serves: Bool) async {
        await run(service) {
            self.walls[runner.id] = try await $0.setRunnerServes(runner.id, wallId: wallId, serves: serves)
        }
    }

    private func run(
        _ service: (any WallAdminService)?, reload: Bool = true, _ work: (any WallAdminService) async throws -> Void
    ) async {
        guard let service, !isBusy else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            try await work(service)
            failure = nil
            if reload {
                await load(service)
            }
        } catch {
            failure = Self.message(for: error)
        }
    }

    static func message(for error: any Error) -> String {
        (error as? WallAdminError)?.errorDescription ?? "Could not reach the instance. Check your connection and try again."
    }
}
