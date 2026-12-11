import Foundation
import Observation

/// "Confirm", as the web's panel: check first (blocks, warnings, counts), then freeze the labels saved at the stamp as
/// the next version.
@MainActor
@Observable
final class TrainingConfirmModel {
    let projectId: UUID
    private let service: any WallTrainingService
    private(set) var check: TrainingCheck?
    private(set) var isBusy = false
    private(set) var message: String?

    init(projectId: UUID, service: any WallTrainingService) {
        self.projectId = projectId
        self.service = service
    }

    /// The labels changed since the check (a save moved the stamp): its answer no longer holds.
    func reset() {
        check = nil
    }

    func runCheck() async {
        await busy {
            check = try await service.check(projectId)
            message = nil
        }
    }

    /// Confirms against `stamp`; answers the version's number, or nil after a refusal (shown).
    func confirm(stamp: Int) async -> Int? {
        var version: Int?
        await busy {
            version = try await service.confirm(projectId, stamp: stamp).version
            message = "Version \(version ?? 0) confirmed."
        }
        return version
    }

    private func busy(_ work: () async throws -> Void) async {
        guard !isBusy else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            try await work()
        } catch {
            message = TrainingText.message(for: error)
            // Whatever was refused, the check before it no longer says what Confirm would do.
            check = nil
        }
    }
}
