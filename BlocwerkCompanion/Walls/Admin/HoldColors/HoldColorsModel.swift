import Foundation
import Observation

/// "Find colours for uncoloured holds": sent once per tap, never again by itself.
@MainActor
@Observable
final class HoldColorsModel {
    let wallId: UUID
    private(set) var isBusy = false
    private(set) var done: String?
    private(set) var failure: String?

    init(wallId: UUID) {
        self.wallId = wallId
    }

    /// True when it was sent: holds may have colours now, with or without an answer.
    func find(with service: (any WallAdminService)?) async -> Bool {
        guard let service, !isBusy else {
            return false
        }
        isBusy = true
        (done, failure) = (nil, nil)
        defer { isBusy = false }
        do {
            done = try await service.suggestHoldColors(wallId).summary
        } catch APIError.rejected(let message) {
            failure = message
        } catch {
            failure = "Could not find hold colours. Try again."
        }
        return true
    }
}
