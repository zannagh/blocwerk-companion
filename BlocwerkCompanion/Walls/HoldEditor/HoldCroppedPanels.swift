import Foundation
import Observation

/// Where the photo the editor shows may not be the one the holds are placed on. After a crop made here that is the
/// cropped panel until the wall is read again. While only the copy saved on the phone could be read it is every panel:
/// a crop may have been made elsewhere. No such editor takes a finger.
@MainActor
@Observable
final class HoldCroppedPanels {
    private var ids: Set<UUID> = []
    /// The wall shown is the copy saved on the phone.
    private(set) var isSavedCopy = false
    private var hasFreshRead = false

    func crop(_ panelId: UUID) {
        ids.insert(panelId)
    }

    func isOld(_ panelId: UUID) -> Bool {
        isSavedCopy || ids.contains(panelId)
    }

    /// The wall was read. False for a saved copy that follows a read from the instance: it is not to be taken, as it is
    /// older than what shows.
    @discardableResult
    func wallRead(isSavedCopy copy: Bool) -> Bool {
        if copy {
            isSavedCopy = !hasFreshRead
            return !hasFreshRead
        }
        ids = []
        isSavedCopy = false
        hasFreshRead = true
        return true
    }
}
