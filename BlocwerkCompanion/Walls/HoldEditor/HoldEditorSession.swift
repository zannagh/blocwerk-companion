import CoreGraphics
import Foundation
import Observation

/// One panel open in the editor: the tool and its options, and what a tap or a drag on the photo does with it. Photo
/// points are 0..1 per axis.
@MainActor
@Observable
final class HoldEditorSession {
    let model: HoldEditorModel
    /// The merge and split tools; nil where they cannot be used (the fixtures).
    let tools: HoldToolsModel?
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

    @ObservationIgnored private let store: UserDefaults
    /// Counted up each time "Usage" is chosen: boulders that could not be read are read again.
    var usageRequests = 0
    var showsMore = false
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
    private var drag: (hold: CGPoint, finger: CGPoint, carried: [UUID: CGPoint])?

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

    /// A merge or split is under way: the holds wait until it is done or cancelled.
    var isToolBusy: Bool {
        tools.map { $0.step != .idle } ?? false
    }

    /// The picked hold whose card shows; it takes the options' place.
    var carded: EditedHold? {
        tool == .select && !isToolBusy ? model.selected : nil
    }

    /// The holds that move along with the one being dragged.
    var carried: Set<UUID> {
        drag.map { Set($0.carried.keys) } ?? []
    }

    /// Undo, redo, a save and another tool end a drag that a finger still holds: what it moves from then on is not counted.
    func undo() {
        cancelRemoval()
        endMove()
        pickedPoint = nil
        takeStep(isRedo: false)
    }

    func redo() {
        cancelRemoval()
        endMove()
        pickedPoint = nil
        takeStep(isRedo: true)
    }

    func save() async {
        cancelRemoval()
        endMove()
        await model.save()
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

    /// Reads the holds again after a merge or split. Of two joined holds the one that stays is picked, so that the
    /// editor does not report the other as gone.
    func toolMadeChange() async {
        if let last = tools?.last, last.otherHoldId == model.selectedId {
            model.selectedId = last.keptHoldId
        }
        await model.load()
    }

    func showWholePhoto() {
        // The stroke is painted where the photo was.
        endReshaping()
        wholePhotoRequests += 1
    }

    func tap(_ holdId: UUID?, at point: CGPoint) {
        endStepNotice()
        if let tools, tools.step != .idle {
            if case .pickingSecond = tools.step, let holdId {
                Task { await tools.pickSecond(holdId) }
            }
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
        case .mark:
            if let holdId {
                model.toggleMarked(holdId)
                lastMarkedId = holdId
            }
        }
    }

    func paintHold(_ id: UUID, _ color: String?) {
        model.change(id) { $0.paint(color) }
    }

    /// Whether the finger's drag is the tool's: drawing a cut, or moving the picked hold it starts on. Else it moves the
    /// photo.
    func beginDrag(at point: CGPoint, onPicked: Bool) -> Bool {
        if isToolBusy {
            // The finger's first points come before the drag is known as one: the cut starts where the finger did.
            if isDrawing {
                tools?.clearStroke()
                tools?.draw(NormalizedPoint(x: point.x, y: point.y))
            }
            return isDrawing
        }
        guard tool == .select, onPicked, pickingBase == nil, let hold = model.selected else {
            return false
        }
        model.beginStep()
        let above = Set(HoldPile(model.holds).above(hold.id))
        let carried = model.holds.filter { above.contains($0.id) }.map { ($0.id, CGPoint(x: $0.x, y: $0.y)) }
        drag = (CGPoint(x: hold.x, y: hold.y), point, Dictionary(carried) { first, _ in first })
        return true
    }

    func drag(to point: CGPoint) {
        if isDrawing {
            tools?.draw(NormalizedPoint(x: point.x, y: point.y))
        } else if let drag, let id = model.selectedId {
            let shift = CGVector(dx: point.x - drag.finger.x, dy: point.y - drag.finger.y)
            let moved = move(id, from: drag.hold, by: shift)
            // What sits on it goes as far as it really went, not as far as the finger.
            for (other, start) in drag.carried {
                move(other, from: start, by: moved)
            }
        }
    }

    /// Puts a hold that far from where it was, but not off the photo; returns how far that is.
    @discardableResult
    private func move(_ id: UUID, from start: CGPoint, by shift: CGVector) -> CGVector {
        let x = min(max(start.x + shift.dx, 0), 1)
        let y = min(max(start.y + shift.dy, 0), 1)
        model.change(id) { ($0.x, $0.y) = (x, y) }
        return CGVector(dx: x - start.x, dy: y - start.y)
    }

    func endDrag() {
        if let tools, isDrawing {
            Task { await tools.endStroke() }
        }
        endMove()
    }

    /// What the last tool had to say is not about the next one. What a save did stays until it is tapped away.
    private func dropHint() {
        if let notice = model.notice, !HoldEditorText.isSaved(notice) {
            model.notice = nil
        }
    }

    private func endMove() {
        endReshaping()
        drag = nil
        model.endStep()
    }

    /// A second finger came: the hold goes back, the cut is dropped.
    func cancelDrag() {
        if isDrawing {
            tools?.clearStroke()
        }
        drag = nil
        model.cancelStep()
    }

    private var isDrawing: Bool {
        if case .drawing = tools?.step {
            return true
        }
        return false
    }
}
