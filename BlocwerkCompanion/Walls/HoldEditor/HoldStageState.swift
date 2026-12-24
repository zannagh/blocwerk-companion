import CoreGraphics
import Foundation

/// What the stage draws, as the editor hands it over.
struct HoldStageState: Equatable {
    var holds: [EditedHold] = []
    var selectedId: UUID?
    var marked: [UUID] = []
    var showsOutlines = true
    /// The holds that stay bright under a highlight, and why; nil without one.
    var lit: [UUID: PanelHoldChange.Kind]?
    /// Under a highlight, the holds with an edit that is not saved: they keep their own lines.
    var unsaved: Set<UUID> = []
    var toolStep = HoldToolsModel.Step.idle
    /// The picked hold is brought into sight and close enough to work on.
    var followsSelection = false
    var wholePhotoRequests = 0
    var obscuredTop: CGFloat = 0
    var obscuredBottom: CGFloat = 0
    var label = ""

    /// The holds a tap can mean: while the second of two is asked for, not the first again.
    var tappable: [EditedHold] {
        guard case .pickingSecond(let first) = toolStep else {
            return holds
        }
        return holds.filter { $0.id != first }
    }

    var picked: EditedHold? {
        holds.first { $0.id == selectedId }
    }

    /// Every hold but the picked one: they share a layer that is redrawn only when one of them changes.
    var others: [EditedHold] {
        showsOutlines || lit != nil ? holds.filter { $0.id != selectedId } : []
    }
}
