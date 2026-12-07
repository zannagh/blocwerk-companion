import Foundation

/// Restore on an archived card, as the web's: who may, and the restore itself (once per boulder at a time), the wall
/// read again, a toast either way.
extension WallViewModel {
    /// The web's rule for the card's Restore: an archived boulder the reader may edit (creator, setter, wall admin).
    nonisolated static func offersRestore(_ boulder: BouldersDocumentBoulder, meta: BoulderMeta?) -> Bool {
        boulder.isArchived && meta?.canEdit == true
    }

    func restore(
        _ boulder: BouldersDocumentBoulder, using service: (any BoulderActionService)?, source: (any WallDataSource)?
    ) async {
        guard restoring.insert(boulder.id).inserted else {
            return
        }
        defer { restoring.remove(boulder.id) }
        guard let service else {
            notice = "Restore failed: \(BoulderActionError.notAvailable.errorDescription ?? "")"
            return
        }
        do {
            try await service.setArchived(wallId, boulderId: boulder.id, archived: false)
            await load(from: source)
            notice = "\"\(boulder.name)\" restored"
        } catch {
            let reason = (error as? LocalizedError)?.errorDescription ?? BoulderActionError.offline.errorDescription ?? ""
            notice = "Restore failed: \(reason)"
        }
    }
}
