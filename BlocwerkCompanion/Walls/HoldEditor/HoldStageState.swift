import UIKit

/// What the stage draws, as the editor hands it over.
struct HoldStageState: Equatable {
    var holds: [EditedHold] = []
    var selectedId: UUID?
    /// The holds that move along with a drag of the picked one; empty without a drag.
    var carried: Set<UUID> = []
    var marked: [UUID] = []
    var showsOutlines = true
    var showsNames = false
    var showsPulls = false
    /// The holds a highlight draws, and how; nil without one.
    var lit: [UUID: HighlightLook]?
    var numbers: [UUID: Int] = [:]
    /// The heat map to lie on the photo.
    var heat: UIImage?
    /// The scan zoom to lie on the photo, under the heat map; nil for the plain photo.
    var sharp: HoldSharpSource?
    var isEditingPicked = false
    /// Under a highlight, the holds with an edit that is not saved: they keep their own lines.
    var unsaved: Set<UUID> = []
    var toolStep = HoldToolsModel.Step.idle
    /// The picked hold waits for a tap on the one it sits on.
    var isPickingBase = false
    /// The direction the picked hold waits for: its arrows show meanwhile.
    var directing: HoldDirection?
    /// The picked hold's outline is edited, with this tool: its points show, or the brush does.
    var showsPoints = false
    var outlineTool = OutlineTool.points
    /// The radius of a brush to show without a finger.
    var brushPreview: CGFloat?
    var pickedPoint: Int?
    /// The picked hold is brought into sight and close enough to work on.
    var followsSelection = false
    /// The "Name" tool: the keyboard takes room from the stage, and the picked hold has to stay in sight above it.
    var isNaming = false
    var wholePhotoRequests = 0
    /// The last undo or redo: with a new one the photo goes to its spot.
    var step: HoldStepNotice?
    /// What the "Pull" tool draws; nil under another tool. It shows every hold's direction.
    var aim: HoldDirection?
    var obscuredTop: CGFloat = 0
    var obscuredBottom: CGFloat = 0
    var label = ""

    /// The holds a tap can mean: while the second of two is asked for, not the first again. A virtual hold is made real
    /// with one that is not virtual, and joined with one that is.
    var tappable: [EditedHold] {
        if isPickingBase {
            return holds.filter { $0.id != selectedId }
        }
        switch toolStep {
        case .pickingSecond(let first):
            return holds.filter { $0.id != first }
        case .makingReal:
            return holds.filter { !$0.isVirtual }
        case .pickingVirtual(let first):
            return holds.filter { $0.isVirtual && $0.id != first }
        case .joiningVirtual:
            return []
        default:
            return holds
        }
    }

    /// A picked hold smaller than this on the screen makes the photo come closer; between points there has to be room.
    var smallHold: CGFloat {
        showsPoints ? 95 : StageViewport.smallHold
    }

    var picked: EditedHold? {
        holds.first { $0.id == selectedId }
    }

    /// The hold tapped to be one with the picked virtual one.
    var second: EditedHold? {
        switch toolStep {
        case .makingReal(_, let id?), .joiningVirtual(_, let id):
            holds.first { $0.id == id }
        default:
            nil
        }
    }

    /// Where the photo goes for it when it was tapped just now or the card over the photo changed: what the question is
    /// about has to be seen.
    func secondSpot(after old: HoldStageState) -> CGPoint? {
        guard let second, second.id != old.second?.id || obscuredBottom != old.obscuredBottom else {
            return nil
        }
        return CGPoint(x: second.x, y: second.y)
    }

    /// What the picked hold sits on.
    var pickedBase: EditedHold? {
        picked?.base.holdId.flatMap { id in holds.first { $0.id == id } }
    }

    /// The holds whose names stand on the photo, beside the picked one. Under a highlight only the bright ones: over a dark
    /// spot a name would belong to nothing.
    var named: [EditedHold] {
        showsNames ? others.filter(isBright) : []
    }

    /// The holds with a notch for their pull direction, beside the picked one; under a highlight only the bright ones.
    var pulled: [EditedHold] {
        showsPulls || aim != nil ? others.filter { $0.pull != nil && isBright($0) } : []
    }

    /// The holds whose suggested pull direction shows, the picked one among them.
    var suggested: [EditedHold] {
        aim == .pull ? holds.filter { $0.proposedPull != nil && ($0.id == selectedId || isBright($0)) } : []
    }

    /// The holds that can get a "?" or a dot for their colour: a highlight says its own, and without outlines the photo
    /// stays clear.
    var colourMarked: [EditedHold] {
        showsOutlines && lit == nil ? others : []
    }

    private func isBright(_ hold: EditedHold) -> Bool {
        lit == nil || lit?[hold.id]?.isFaint == false
    }

    /// Every hold that stays where it is while the picked one is dragged: they share a layer that is redrawn only when one
    /// of them changes.
    var others: [EditedHold] {
        showsOutlines || showsNames || showsPulls || aim != nil || lit != nil ? holds.filter { $0.id != selectedId && !carried.contains($0.id) } : []
    }
}
