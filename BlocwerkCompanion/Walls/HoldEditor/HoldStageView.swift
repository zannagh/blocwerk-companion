import SwiftUI
import UIKit

/// The editor's photo with its holds: one layer for the photo, one for all holds but the picked one, and one for the
/// picked hold, which is redrawn on every frame.
final class HoldStageView: UIView {
    let session: HoldEditorSession
    private let photoView = UIImageView()
    let heatView = UIImageView()
    private let holdsView = HoldLayerView()
    /// Under a highlight, the dark beyond the holds' layer while that is only moved along with a finger.
    private let darkEdge = CAShapeLayer()
    /// Under a highlight, the photo inside the picked hold: it stays bright while the hold is dragged.
    private let pickedPhoto = UIImageView()
    let pickedHeat = UIImageView()
    private let pickedMask = CAShapeLayer()
    private let pickedLayer = CAShapeLayer()
    /// The holds that move along with the picked one, redrawn with it.
    let carriedLayer = CAShapeLayer()
    let pickedName = UIImageView()
    let pullArrow = HoldPullArrowLayer()
    /// The name `pickedName` was drawn for.
    var drawnName: String?
    private let toolLayer = CALayer()
    let pointsLayer = OutlinePointsLayer()
    let lens = OutlineLens()
    let pointPress = UILongPressGestureRecognizer()
    /// Where the finger on a point came down, and where it is.
    var pressStart: CGPoint?
    var finger = CGPoint.zero
    private(set) var state = HoldStageState()
    var viewport: StageViewport?
    private(set) var flight: Task<Void, Never>?
    private(set) var flightTarget: StageViewport?
    /// A card went or shrank: the photo comes down once the stage has its new size.
    private var isUncovered = false
    /// The picked hold has to come into sight, above a card into the middle of what is left of the stage, once the stage has its new size: a card or the keyboard changes that too.
    private var wantsSight = false
    /// The spot of an undone or redone step, which has to come into sight likewise.
    private var soughtSpot: CGPoint?
    /// A finger is moving or zooming the photo: the holds wait to be redrawn.
    var isMoving = false
    /// The tool's own drag is under way.
    var isDragging = false
    var lastTap = Date.distantPast
    /// Where the finger came down: a fast one is already far away when its movement is known as a drag.
    var touchStart: CGPoint?

    init(session: HoldEditorSession) {
        self.session = session
        super.init(frame: .zero)
        clipsToBounds = true
        photoView.contentMode = .scaleToFill
        holdsView.isOpaque = false
        holdsView.isUserInteractionEnabled = false
        holdsView.contentMode = .redraw
        darkEdge.fillRule = .evenOdd
        darkEdge.fillColor = HighlightLook.dark.cgColor
        pickedPhoto.contentMode = .scaleToFill
        pickedPhoto.layer.mask = pickedMask
        pickedMask.fillRule = .evenOdd
        pickedLayer.fillRule = .evenOdd
        addHeat()
        pickedPhoto.addSubview(pickedHeat)
        addSubview(photoView)
        addSubview(heatView)
        layer.addSublayer(darkEdge)
        addSubview(holdsView)
        addSubview(pickedPhoto)
        layer.addSublayer(carriedLayer)
        layer.addSublayer(pickedLayer)
        layer.addSublayer(toolLayer)
        layer.addSublayer(pullArrow)
        addSubview(pickedName)
        layer.addSublayer(pointsLayer)
        isAccessibilityElement = true
        accessibilityTraits = .allowsDirectInteraction
        addGestures()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("not used")
    }

    var photo: UIImage? {
        photoView.image
    }

    /// The magnifier is in the window, not in here: it goes along when the stage does.
    override func willMove(toWindow newWindow: UIWindow?) {
        super.willMove(toWindow: newWindow)
        if newWindow == nil {
            session.cancelReshaping()
            lens.ended()
        }
    }

    func show(_ photo: UIImage, _ next: HoldStageState) {
        photoView.image = photo
        pickedPhoto.image = photo
        accessibilityLabel = next.label
        let old = state
        state = next
        showHeat(next)
        guard viewport != nil else {
            setNeedsLayout()
            return
        }
        viewport?.obscuredTop = next.obscuredTop
        viewport?.obscuredBottom = next.obscuredBottom
        if old.others != next.others || old.marked != next.marked || old.lit != next.lit || old.numbers != next.numbers
            || old.unsaved != next.unsaved || old.suggested != next.suggested
            || old.showsOutlines != next.showsOutlines || old.showsNames != next.showsNames || old.showsPulls != next.showsPulls || old.aim != next.aim
            || holdsView.hasStaleNames(for: next) {
            redrawHolds()
        }
        follow()
        if let spot = next.step?.id != old.step?.id ? next.step?.spot : next.secondSpot(after: old) {
            soughtSpot = spot
            setNeedsLayout()
        }
        if next.wholePhotoRequests != old.wholePhotoRequests, let shown = viewport {
            var whole = StageViewport(photo: shown.photo, view: shown.view)
            whole.obscuredTop = shown.obscuredTop
            whole.obscuredBottom = shown.obscuredBottom
            fly(to: whole)
        } else if next.followsSelection, next.selectedId != nil, next.second == nil,
                  next.selectedId != old.selectedId || next.smallHold > old.smallHold
                    || (next.obscuredBottom > 0 && next.obscuredBottom != old.obscuredBottom) {
            wantsSight = true
            setNeedsLayout()
        } else if next.obscuredBottom < old.obscuredBottom {
            isUncovered = true
            setNeedsLayout()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0, let photo = photoView.image else {
            return
        }
        if viewport?.view != bounds.size {
            fit(photo.size)
            wantsSight = wantsSight || (state.followsSelection && (state.obscuredBottom > 0 || state.isNaming))
        }
        if isUncovered, let shown = viewport {
            isUncovered = false
            if shown.covering() != shown {
                fly(to: shown.covering())
            }
        }
        if wantsSight {
            wantsSight = false
            bringPickedIntoSight()
        }
        if let spot = soughtSpot {
            soughtSpot = nil
            bringIntoSight(spot)
        }
    }

    /// Opens the photo in the stage, or keeps it where it is in a stage of a new size.
    private func fit(_ photo: CGSize) {
        if viewport == nil {
            viewport = .opening(photo: photo, view: bounds.size)
            viewport?.obscuredTop = state.obscuredTop
            viewport?.obscuredBottom = state.obscuredBottom
        } else {
            viewport?.resize(to: bounds.size)
            // A flight under way was meant for the old size.
            if var target = flightTarget {
                target.resize(to: bounds.size)
                fly(to: target)
            }
        }
        holdsView.transform = .identity
        holdsView.frame = bounds.insetBy(dx: -bounds.width * HoldLayerView.margin, dy: -bounds.height * HoldLayerView.margin)
        redrawHolds()
        follow()
    }

    func redrawHolds() {
        if let viewport {
            holdsView.show(state, viewport: viewport)
        }
    }

    /// Puts every layer where the viewport says, without redrawing the other holds.
    func follow() {
        guard let viewport else {
            return
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        photoView.frame = viewport.frame
        followHeat(viewport)
        holdsView.transform = holdsView.drawn.map { viewport.transform(from: $0) } ?? .identity
        showDarkEdge(viewport)
        showCarried(viewport)
        showPicked(viewport)
        showPickedName(viewport)
        showPickedPull(viewport)
        showToolStrokes(viewport)
        showPoints(viewport)
        CATransaction.commit()
        session.photoSize = viewport.size
    }

    /// Stops where the photo is now, with the holds drawn for that place.
    func settle() {
        if flightTarget != nil {
            stopFlight()
            redrawHolds()
            follow()
        }
    }

    func stopFlight() {
        flight?.cancel()
        flight = nil
        flightTarget = nil
    }

    func fly(to target: StageViewport) {
        stopFlight()
        guard let start = viewport, !UIAccessibility.isReduceMotionEnabled else {
            viewport = target
            redrawHolds()
            follow()
            return
        }
        flightTarget = target
        flight = Task { [weak self] in
            for frame in 1...15 {
                try? await Task.sleep(for: .milliseconds(16))
                guard !Task.isCancelled else {
                    return
                }
                self?.viewport = start.interpolated(to: target, at: CGFloat(frame) / 15)
                self?.follow()
            }
            self?.flightTarget = nil
            self?.redrawHolds()
            self?.follow()
        }
    }

    private func showDarkEdge(_ viewport: StageViewport) {
        guard state.lit != nil else {
            darkEdge.path = nil
            return
        }
        let path = CGMutablePath()
        path.addRect(viewport.frame)
        // A flight across the photo can leave the layer wholly beside it.
        let drawn = viewport.frame.intersection(holdsView.frame)
        if !drawn.isNull {
            path.addRect(drawn)
        }
        darkEdge.path = path
    }

    private func showPicked(_ viewport: StageViewport) {
        pickedPhoto.isHidden = state.lit == nil || state.picked == nil
        guard let hold = state.picked else {
            pickedLayer.path = nil
            return
        }
        if state.lit != nil {
            pickedPhoto.frame = viewport.frame
            pickedMask.path = HoldOutline.path(hold, in: viewport.size).cgPath
        }
        pickedLayer.isHidden = state.showsPoints
        pickedLayer.path = HoldOutline.path(hold, in: viewport.size).offsetBy(dx: viewport.origin.x, dy: viewport.origin.y).cgPath
        pickedLayer.fillColor = state.lit == nil ? UIColor(HoldPalette.fill(hold.color, alpha: 0.35)).cgColor : nil
        pickedLayer.strokeColor = UIColor(Color.bwAccent).resolvedColor(with: traitCollection).cgColor
        pickedLayer.lineWidth = 3
        let dash = HoldOutline.dash(hold, in: viewport.size)
        pickedLayer.lineDashPattern = dash.isEmpty ? nil : dash.map { NSNumber(value: $0) }
    }

    private func showToolStrokes(_ viewport: StageViewport) {
        let base = state.showsPoints ? nil : state.pickedBase
        let strokes = HoldToolsDrawing.strokes(state.toolStep, holds: state.holds, size: viewport.size)
            + HoldToolsDrawing.base(base, size: viewport.size)
        toolLayer.sublayers = strokes.map { stroke in
            let shape = CAShapeLayer()
            shape.path = stroke.path.offsetBy(dx: viewport.origin.x, dy: viewport.origin.y).cgPath
            shape.fillColor = nil
            shape.strokeColor = UIColor(stroke.color).resolvedColor(with: traitCollection).cgColor
            shape.lineWidth = stroke.width
            shape.lineCap = .round
            shape.lineDashPattern = stroke.dash.isEmpty ? nil : stroke.dash.map { NSNumber(value: $0) }
            return shape
        }
    }
}
