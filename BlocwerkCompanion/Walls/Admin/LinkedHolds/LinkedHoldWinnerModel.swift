import Foundation
import Observation

/// The "Panel that wins for linked holds" card: reads the setting, and stores a choice; after each save it shows what
/// the instance has stored. Choosing changes no hold until linked holds are brought in line the next time.
@MainActor
@Observable
final class LinkedHoldWinnerModel {
    let wallId: UUID
    private(set) var setting: LinkedHoldWinner?
    private(set) var isBusy = false
    private(set) var isSaved = false
    private(set) var failure: String?

    init(wallId: UUID) {
        self.wallId = wallId
    }

    func load(_ service: (any WallAdminService)?) async {
        guard let service else {
            failure = "Sign in to change this wall."
            return
        }
        do {
            setting = try await service.linkedHoldWinner(wallId)
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = Self.message(error, loading: true)
        }
    }

    /// Stores `cell` (nil: the default) unless it is what is stored already.
    func choose(_ cell: LinkedHoldCell?, _ service: (any WallAdminService)?) async {
        guard let service, cell != setting?.chosen || (cell == nil && setting?.isStored == true) else {
            return
        }
        isBusy = true
        isSaved = false
        defer { isBusy = false }
        do {
            setting = try await service.setLinkedHoldWinner(wallId, panel: cell)
            isSaved = true
            failure = nil
        } catch {
            // Show what is actually stored, as the web reloads either way; the refusal stays shown after it.
            await load(service)
            failure = Self.message(error, loading: false)
        }
    }

    static func message(_ error: any Error, loading: Bool) -> String {
        switch error as? WallAdminError {
        case .refused(let message), .failed(let message): return message
        default: break
        }
        if case WallAdminError.notAvailable = error {
            return "This instance does not let the app choose the panel for linked holds yet."
        }
        return loading ? "Could not load this setting." : "Could not save this setting. Nothing was changed."
    }
}
