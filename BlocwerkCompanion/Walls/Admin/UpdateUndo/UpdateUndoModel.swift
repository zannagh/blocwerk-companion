import Foundation
import Observation

/// The card that undoes the last update. The question is about exactly the offer on screen: the instance refuses it when
/// the wall changed since, and then the new offer is shown and asked about anew.
@MainActor
@Observable
final class UpdateUndoModel {
    let wallId: UUID
    /// Nil until read, and where the instance does not offer it.
    private(set) var state: UpdateUndoState?
    private(set) var isBusy = false
    /// That the update was undone.
    private(set) var done: String?
    /// Why it was not.
    private(set) var failure: String?

    init(wallId: UUID) {
        self.wallId = wallId
    }

    var isShown: Bool {
        state?.offer != nil || state?.blocked != nil || done != nil || failure != nil
    }

    /// A failed read keeps what was read before.
    func load(from service: (any UpdateUndoService)?) async {
        guard let service, !isBusy else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            state = try await service.state(wallId: wallId)
        } catch {
            return
        }
    }

    /// Undoes the update as it was asked about; true when the wall is to be read again.
    func undo(_ offer: UpdateUndoOffer, with service: (any UpdateUndoService)?) async -> Bool {
        guard let service, !isBusy else {
            return false
        }
        isBusy = true
        (done, failure) = (nil, nil)
        defer { isBusy = false }
        do {
            try await service.undo(wallId: wallId, offer)
            done = UpdateUndoText.undone(offer)
        } catch {
            failure = WallTakeBackError.message(
                for: error, failed: "The update could not be undone. Look at the wall before you try again.")
        }
        // Never the old offer: it was taken, or the wall is not the one it was made for.
        state = try? await service.state(wallId: wallId)
        return true
    }
}
