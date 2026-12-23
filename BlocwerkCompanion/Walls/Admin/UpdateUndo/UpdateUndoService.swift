import Foundation

/// "Undo the last update" for a wall's admins. Never queued: the wall would have changed by then.
protocol UpdateUndoService: Sendable {
    /// Nil on an older server, or for a reader who is no admin.
    func state(wallId: UUID) async throws -> UpdateUndoState?
    func undo(wallId: UUID, _ offer: UpdateUndoOffer) async throws
}
