import Foundation
import Observation

/// The way out of a gym for a wall. It can't be put back, so nothing is sent a second time by itself.
@MainActor
@Observable
final class WallGymModel {
    let wallId: UUID
    /// Nil until it was read, and for a wall in no gym, a reader who may not take it out and an older instance.
    private(set) var gym: WallGym?
    /// Set once the wall is not in the gym any more: the page is left.
    private(set) var left: WallGym?
    private(set) var message: String?
    /// No answer came and what stands could not be read: only looking again is offered.
    private(set) var isUnclear = false
    private(set) var isBusy = false

    init(wallId: UUID) {
        self.wallId = wallId
    }

    /// A failed read shows no card; the settings stay usable.
    func load(_ service: (any WallAdminService)?) async {
        guard let service, !isBusy, !isUnclear else {
            return
        }
        gym = try? await service.wallGym(wallId)
    }

    func takeOut(_ service: (any WallAdminService)?) async {
        guard let service, let gym, !isBusy, !isUnclear else {
            return
        }
        isBusy = true
        message = nil
        defer { isBusy = false }
        do {
            try await service.takeOutOfGym(wallId)
            left = gym
        } catch WallAdminError.offline {
            await readWhatStands(service, from: gym, reason: nil)
        } catch WallAdminError.failed(let reason) {
            await readWhatStands(service, from: gym, reason: reason)
        } catch {
            // A first send whose answer was lost may have taken it out: the card goes if there is nothing to offer now.
            do {
                self.gym = try await service.wallGym(wallId)
            } catch {}
            message = (error as? WallAdminError)?.errorDescription ?? "That did not work. Try again."
        }
    }

    func checkAgain(_ service: (any WallAdminService)?) async {
        guard let service, let gym, !isBusy else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        await readWhatStands(service, from: gym, reason: nil)
    }

    /// The wall may have left the gym all the same.
    private func readWhatStands(_ service: any WallAdminService, from before: WallGym, reason: String?) async {
        let reason = reason ?? "No answer came."
        do {
            if let read = try await service.wallGym(wallId) {
                gym = read
                message = "\(reason) The wall is still in the gym."
            } else {
                message = nil
                left = before
            }
            isUnclear = false
        } catch {
            message = "\(reason) The wall may or may not be out of the gym."
            isUnclear = true
        }
    }
}
