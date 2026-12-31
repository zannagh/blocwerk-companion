import CoreGraphics
import Foundation
import Observation

/// One panel open in the editor: the tool and its options, and what a tap or a drag on the photo does with it. Photo
/// points are 0..1 per axis.
@MainActor
@Observable
final class HoldEditorSession {
    let model: HoldEditorModel
    /// The merge and split tools; nil where they cannot be used (the fixtures), and on a training photo until the
    /// instance said it has them.
    private(set) var tools: HoldToolsModel?
    /// The holds are being read, or read again: after a tool, a re-detect or a crop, or for the newest labels.
    var isReadingChange = false
    /// The read the panel was opened with did not get its holds.
    var hasFailedFirstRead = false
    /// The wall editor's cropped panels; nil where photos are not cropped.
    var croppedPanels: HoldCroppedPanels?
    /// Of a training photo, what its labels say beyond what a hold says; nil on a wall.
    var labels: TrainingLabelHolder?
    /// The instance has said it takes "Right" on the training photo's labels.
    var offersRight = false
    /// A "Right" is on its way: the holds wait, so that no save goes against the stamp it moves.
    var isSayingRight = false
    private static let pickColour = "Pick a colour first, then tap holds."
    private(set) var tool = HoldEditorTool.select
    /// What the Add tool gives a new hold.
    var newHold = NewHoldLook()
    /// The colour each tapped hold gets; nil until one is chosen.
    var paint: HoldPaint? {
        didSet {
            if model.notice == Self.pickColour {
                model.notice = nil
            }
        }
    }
    /// "Copy look": the hold that gives it, once one is tapped.
    var copiedHoldId: UUID?
    /// What "Copy look" takes from it.
    var copiedParts: Set<LookPart> = [.colour, .gripType]
    var layers: HoldLayers {
        didSet { layers.keep(in: store) }
    }

    /// The open photo's scan zoom; nil where the wall has none. `layers.sharp` says whether it shows.
    var sharpPicture: HoldSharpSource?

    @ObservationIgnored private let store: UserDefaults
    /// Counted up each time "Usage" is chosen: boulders that could not be read are read again.
    var usageRequests = 0
    var showsMore = false
    /// What the "Pull" tool draws.
    var pullMode = HoldDirection.pull {
        didSet { endMove() }
    }
    /// The hold that was chosen before a finger's drag took another one for its pull.
    @ObservationIgnored var chosenBeforeDrag: UUID??
    /// Why the last tap was not taken as the hold the picked one sits on.
    var basePickRefusal: String?
    /// The hold the walk went on to by itself, and when. Not observed: nothing on the card changes with it.
    @ObservationIgnored var arrival: (id: UUID, time: TimeInterval)?
    var highlight: HoldHighlight
    /// The hold whose removal waits for a yes.
    var removalId: UUID?
    /// The hold the Mark tool marked last.
    var lastMarkedId: UUID?
    /// What the last undo or redo did; see `stepNotice`.
    var lastStep: HoldStepNotice?
    /// Counted up each time the whole photo is asked for.
    private(set) var wholePhotoRequests = 0
    /// The outline's point that was tapped or moved last. It is let go when the outline gets other points, as when a save
    /// brings someone else's.
    var pickedPoint: Int? {
        get { pointPick.flatMap { $0.count == pointCount ? $0.index : nil } }
        set { pointPick = newValue.map { ($0, pointCount) } }
    }

    private var pointPick: (index: Int, count: Int)?
    private var pointCount: Int {
        model.selected.map { OutlinePoints($0).points.count } ?? 0
    }

    /// What a finger does to the outline.
    var outlineTool = OutlineTool.points {
        didSet {
            dropHint()
            endStepNotice()
            endReshaping()
            pickedPoint = nil
        }
    }
    /// The brush's and the eraser's, in points on the screen.
    var brushRadius: CGFloat = 18
    /// The size is being set: the brush shows in the middle of the photo.
    var isSizingBrush = false
    /// One point of the outline under a finger, or a stroke on it; `outlineDrag` and `outlineStroke` are what they still
    /// mean.
    @ObservationIgnored var heldPoint: OutlineDrag?
    @ObservationIgnored var heldStroke: OutlineStroke?
    /// A finger tilting the outline; `outlineTilt` is what it still means.
    @ObservationIgnored var heldTilt: OutlineTilt?
    /// The photo's size on the screen, as the stage shows it.
    @ObservationIgnored var photoSize = CGSize.zero
    /// Where the picked hold, the finger and the holds that sit on the picked one were when its drag began.
    @ObservationIgnored var drag: (hold: CGPoint, finger: CGPoint, carried: [UUID: CGPoint])?
    /// The direction that is asked for, and `model.picks` when it was; see `pickingDirection`.
    var directionPick: (direction: HoldDirection, picks: Int)?
    /// The finger that gives it.
    @ObservationIgnored var directionDrag: HoldDirectionDrag?

    /// `previous` is the session of the photo that was open before: what it showed stays on.
    init(
        model: HoldEditorModel, tools: HoldToolsModel?, after previous: HoldEditorSession? = nil,
        store: UserDefaults = HoldLayers.store
    ) {
        self.store = store
        self.model = model
        self.tools = tools
        highlight = previous?.highlight.onAnotherPhoto ?? HoldHighlight()
        layers = previous?.layers ?? HoldLayers(kept: store)
    }

    /// The instance has said it can cut and join the training photo's labels.
    func offerTools(_ offered: HoldToolsModel) {
        tools = offered
        model.offers = .cuttableLabels
    }

    /// The picked hold whose card shows; it takes the options' place.
    var carded: EditedHold? {
        tool == .select && !isAnsweringTool ? model.selected : nil
    }

    /// Undo, redo, a save and another tool end a drag that a finger still holds: what it moves from then on is not counted.
    func undo() {
        guard !isToolWorking else {
            return
        }
        cancelRemoval()
        endMove()
        pickedPoint = nil
        takeStep(isRedo: false)
    }

    func redo() {
        guard !isToolWorking else {
            return
        }
        cancelRemoval()
        endMove()
        pickedPoint = nil
        takeStep(isRedo: true)
    }

    func save() async {
        guard !isToolWorking else {
            return
        }
        cancelRemoval()
        endMove()
        let stamp = labels?.stamp
        await model.save()
        // After a save of the labels the instance undoes no earlier cut or join.
        if labels?.stamp != stamp {
            tools?.last = nil
        }
    }

    func choose(_ next: HoldEditorTool) {
        dropHint()
        endStepNotice()
        cancelRemoval()
        endMove()
        cancelBasePick()
        model.endTyping()
        tools?.putAway()
        tool = next
        copiedHoldId = nil
        pickedPoint = nil
        showsMore = false
        if !next.keepsSelection {
            model.selectedId = nil
        }
    }

    func showWholePhoto() {
        // The stroke is painted where the photo was.
        endReshaping()
        wholePhotoRequests += 1
    }

    func tap(_ holdId: UUID?, at point: CGPoint) {
        guard !isLocked else {
            return
        }
        endStepNotice()
        if pickingDirection != nil {
            aimDirection(at: point)
            return
        }
        if let tools, tools.step != .idle {
            holdId.map { pickForTool($0, tools) }
            return
        }
        if let upper = pickingBase {
            putPicked(upper, on: holdId)
            return
        }
        switch tool {
        case .select, .name, .shape:
            if holdId != model.selectedId {
                // Back on a hold after another one, what is typed is a step of undo of its own.
                model.endTyping()
                showsMore = false
                pickedPoint = nil
            }
            model.selectedId = holdId
            holdId.map { highlight.arrive(at: $0, in: walkHolds) }
        case .add:
            // The stage is larger than the photo: beside it there is nothing to add to.
            if (0...1).contains(point.x), (0...1).contains(point.y) {
                model.add(x: point.x, y: point.y, look: newHold)
            }
        case .remove:
            holdId.map(askToRemove)
        case .colour:
            if let paint {
                holdId.map { paintHold($0, paint.color) }
            } else if holdId != nil {
                model.notice = Self.pickColour
            }
        case .copy:
            holdId.map(copyLook)
        case .pull:
            tapForPull(holdId, at: point)
        case .mark:
            if let holdId {
                model.toggleMarked(holdId)
                lastMarkedId = holdId
            }
        }
    }

    /// While a tool is under way a tap only answers its question.
    private func pickForTool(_ holdId: UUID, _ tools: HoldToolsModel) {
        if case .pickingSecond = tools.step {
            Task { await tools.pickSecond(holdId) }
        } else if let hold = model.holds.first(where: { $0.id == holdId }) {
            tools.pick(hold)
        }
    }

    func paintHold(_ id: UUID, _ color: String?) {
        model.change(id) { $0.paint(color) }
    }

    /// What the last tool had to say is not about the next one. What a save did stays until it is tapped away.
    private func dropHint() {
        if let notice = model.notice, !HoldEditorText.isSaved(notice) {
            model.notice = nil
        }
    }
}
