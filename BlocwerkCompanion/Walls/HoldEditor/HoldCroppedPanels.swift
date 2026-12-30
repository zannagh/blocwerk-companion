import Foundation
import Observation

/// The panels whose photo was cropped and whose wall has not been read since. Their holds come in the new photo's
/// coordinates while the old photo may still show, so none of their editors takes a finger until then.
@MainActor
@Observable
final class HoldCroppedPanels {
    private var ids: Set<UUID> = []

    func crop(_ panelId: UUID) {
        ids.insert(panelId)
    }

    func isOld(_ panelId: UUID) -> Bool {
        ids.contains(panelId)
    }

    /// The wall was read. A copy saved on the phone may still name the old photos.
    func wallRead(isSavedCopy: Bool) {
        if !isSavedCopy {
            ids = []
        }
    }
}
