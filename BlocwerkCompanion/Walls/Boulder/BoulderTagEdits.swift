import Foundation
import Observation

/// The boulder page's chip taps: the new value shows at once and the chips hold still from the tap until the save
/// answers; a refusal puts the old value back and says why, as the web's panels do.
@MainActor
@Observable
final class BoulderTagEdits {
    enum Field {
        case styles
        case holdTypes
    }

    /// A tap's value until the wall is read again; nil shows the boulder's own.
    private(set) var styles: Int?
    private(set) var holdTypes: Int?
    private(set) var isSaving = false
    private(set) var failure: String?

    func shown(_ field: Field) -> Int? {
        field == .styles ? styles : holdTypes
    }

    /// Shows `next` and marks the save as running, before any task starts (so a second tap is refused at once).
    /// Returns the value to go back to, or nil when a save is already running.
    func begin(_ field: Field, to next: Int) -> Int?? {
        guard !isSaving else {
            return nil
        }
        let previous = shown(field)
        set(field, next)
        isSaving = true
        failure = nil
        return .some(previous)
    }

    /// Saves what `begin` showed; on a refusal goes back to `previous`.
    func finish(
        _ field: Field, _ next: Int, previous: Int?, save: (Int) async throws -> Void, reload: () async -> Void
    ) async {
        defer { isSaving = false }
        do {
            try await save(next)
            await reload()
        } catch {
            set(field, previous)
            failure = (error as? BoulderActionError)?.errorDescription ?? "The change could not be saved. Try again."
        }
    }

    /// The wall was read again: the boulder's own values count.
    func reset() {
        styles = nil
        holdTypes = nil
    }

    private func set(_ field: Field, _ value: Int?) {
        switch field {
        case .styles: styles = value
        case .holdTypes: holdTypes = value
        }
    }
}
