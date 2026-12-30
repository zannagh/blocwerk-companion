import Foundation
import Observation

/// The wall's card in Wall Settings, as the web's: the switch, and making training photos now.
@MainActor
@Observable
final class TrainingWallModel {
    let wallId: UUID
    /// Nil for anybody but the owner, from an older instance, and while it cannot be read: the card is not there then.
    private(set) var state: TrainingWall?
    private(set) var offer: TrainingWallOffer?
    private(set) var made: TrainingWallMade?
    private(set) var failure: String?
    private(set) var isBusy = false

    init(wallId: UUID) {
        self.wallId = wallId
    }

    func load(_ service: any TrainingWallService) async {
        if let read = try? await service.wall(wallId) {
            state = read
        }
    }

    /// Where a wall update ends: what can be made, asked only of an owner whose switch is on and has nothing to read first.
    /// An offer that cannot be read is no reason to disturb the page.
    func offerAfterUpdate(_ service: any TrainingWallService) async {
        await load(service)
        guard let state, state.on, state.canSwitchOn, !state.textChanged, state.notice == nil else {
            return
        }
        offer = try? await service.offer(wallId)
    }

    /// Something to make, or what was just made.
    var hasOffer: Bool {
        made != nil || offer?.open.isEmpty == false
    }

    func readNotice(_ service: any TrainingWallService) async {
        guard let version = state?.notice?.version else {
            return
        }
        await change(service) {
            try await service.readNotice(version: version)
        }
    }

    /// Agrees to the shown text; a changed one is read and shown instead.
    func switchOn(_ service: any TrainingWallService, textVersion: Int) async -> Bool {
        await change(service) {
            _ = try await service.switchOn(wallId, textVersion: textVersion)
        }
    }

    func switchOff(_ service: any TrainingWallService) async {
        await change(service) {
            try await service.switchOff(wallId)
            (offer, made) = (nil, nil)
        }
    }

    /// Reads what can be made now.
    func showOffer(_ service: any TrainingWallService) async {
        await change(service) {
            made = nil
            offer = try await service.offer(wallId)
        }
    }

    func dismissOffer() {
        (offer, made, failure) = (nil, nil, nil)
    }

    func makePhotos(_ service: any TrainingWallService) async {
        guard let generation = offer?.generation else {
            return
        }
        await change(service) {
            made = try await service.makePhotos(wallId, generation: generation)
        }
    }

    /// One change at a time, then the switch as the instance has it; a refusal is shown.
    @discardableResult
    private func change(_ service: any TrainingWallService, _ work: () async throws -> Void) async -> Bool {
        guard !isBusy else {
            return false
        }
        isBusy = true
        failure = nil
        defer { isBusy = false }
        do {
            try await work()
            await load(service)
            return true
        } catch {
            failure = TrainingText.message(for: error)
            await load(service)
            return false
        }
    }
}
