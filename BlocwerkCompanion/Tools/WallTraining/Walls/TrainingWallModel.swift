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
    /// The wall as it was read for the question before switching off; nil while nothing is asked.
    private(set) var switchOffQuestion: TrainingWall?
    /// The number of photos changed between the question and the yes.
    private(set) var hasCountChanged = false
    /// "Not this time" was said: the offer does not come by itself again.
    private var isDeclined = false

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
        guard !isDeclined, let state, state.on, state.canSwitchOn, !state.textChanged, state.notice == nil else {
            return
        }
        offer = try? await service.offer(wallId)
    }

    /// Something to make, or what was just made.
    var hasOffer: Bool {
        made != nil || offer?.open.isEmpty == false || (failure != nil && offer != nil)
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

    /// Asks with the photos there are now: more may have been made on the web since the card was read.
    func askToSwitchOff(_ service: any TrainingWallService) async {
        var now: TrainingWall?
        await change(service) {
            now = try await service.wall(wallId)
        }
        if let now {
            ask(now, countChanged: false)
        }
    }

    /// Only once nothing is under way any more: a yes given while the wall is still being read would be ignored.
    private func ask(_ wall: TrainingWall, countChanged: Bool) {
        hasCountChanged = countChanged
        switchOffQuestion = wall.on ? wall : nil
    }

    func dropSwitchOffQuestion() {
        switchOffQuestion = nil
    }

    /// The yes to `asked`. It deletes photos, so another number than the one shown is asked about again instead.
    func switchOff(_ service: any TrainingWallService, asked: TrainingWall) async {
        var changed: TrainingWall?
        await change(service) {
            let now = try await service.wall(wallId)
            guard now.photos == asked.photos else {
                changed = now
                return
            }
            try await service.switchOff(wallId)
            (offer, made) = (nil, nil)
        }
        if let changed {
            ask(changed, countChanged: true)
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
        isDeclined = true
        (offer, made, failure) = (nil, nil, nil)
    }

    func makePhotos(_ service: any TrainingWallService) async {
        guard let generation = offer?.generation else {
            return
        }
        let isMade = await change(service) {
            made = try await service.makePhotos(wallId, generation: generation)
        }
        // A refused offer is out of date: the next press is made from what is there now.
        if !isMade, let read = try? await service.offer(wallId) {
            offer = read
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
