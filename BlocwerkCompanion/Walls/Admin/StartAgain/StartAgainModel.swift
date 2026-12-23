import Foundation
import Observation

/// The card that empties a wall. The question is always about an offer read just before it, and one answer to it sends
/// one request.
@MainActor
@Observable
final class StartAgainModel {
    let wallId: UUID
    /// Nil until read, and where it is not offered.
    private(set) var offer: StartAgainOffer?
    /// The offer the question is about.
    private(set) var asked: StartAgainOffer?
    private(set) var isBusy = false
    /// That the wall is empty now, or why not.
    private(set) var message: String?

    init(wallId: UUID) {
        self.wallId = wallId
    }

    var isShown: Bool {
        offer != nil || message != nil
    }

    /// A failed read keeps what was read before.
    func load(from service: (any StartAgainService)?) async {
        guard let service, !isBusy else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            offer = try await service.offer(wallId: wallId)
        } catch {
            return
        }
    }

    /// Reads the offer again and asks about that one.
    func ask(with service: (any StartAgainService)?) async {
        guard let service, !isBusy else {
            return
        }
        isBusy = true
        message = nil
        defer { isBusy = false }
        do {
            offer = try await service.offer(wallId: wallId)
            guard let offer else {
                message = "This wall can't start again any more."
                return
            }
            asked = offer.stopped == nil ? offer : nil
        } catch {
            message = "The wall could not be read. Nothing was changed, please try again."
        }
    }

    func dismiss() {
        asked = nil
    }

    /// Empties the wall as it was asked about; true when it was, or may have been, so the wall is read again.
    func startAgain(_ confirmed: StartAgainOffer, with service: (any StartAgainService)?) async -> Bool {
        asked = nil
        guard let service, !isBusy else {
            return false
        }
        isBusy = true
        message = nil
        defer { isBusy = false }
        do {
            try await service.startAgain(wallId: wallId, scanId: confirmed.scanId)
            offer = nil
            message = "The wall is empty. Process the scan once more, or upload a new one."
        } catch {
            message = WallTakeBackError.message(
                for: error, failed: "The wall could not be started again. Look at the wall before you try again.")
            offer = try? await service.offer(wallId: wallId)
        }
        return true
    }
}
