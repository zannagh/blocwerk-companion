import Foundation

extension DebugLaunch {
    /// `-bwHoldChanges YES`: the hold editor's fixtures come from a wall that has just had an update.
    static var hasHoldChanges: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwHoldChanges")
        #else
        false
        #endif
    }

    /// What that update did to the hold at this place of the list: about every third one is of some kind.
    static func holdChange(at index: Int, kept: Bool) -> PanelHoldChange? {
        if kept || index % 23 == 4 {
            return PanelHoldChange(kind: .notFound, text: "Not found by the last update")
        }
        return switch index % 12 {
        case 0: PanelHoldChange(kind: .new, text: PanelHoldChange.newText)
        case 5: PanelHoldChange(kind: .moved, text: "Moved 6 cm")
        case 9: PanelHoldChange(kind: .changed, text: "Marked as changed")
        default: nil
        }
    }
}
