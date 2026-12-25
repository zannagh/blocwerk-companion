import SwiftUI
import UIKit

/// A panel's photo with the holds on it, the dashed outline where the missing one was and the outline of what was
/// tapped. One finger moves it, two zoom it, a double tap comes closer.
final class LookOverStageView: UIView {
    var tapped: (CGPoint) -> Void = { _ in }
    var moved: () -> Void = {}

    private let photoView = UIImageView()
    private let holdsEdge = LookOverStageView.line(.black.withAlphaComponent(0.6), width: 3)
    private let holdsLine = LookOverStageView.line(.white, width: 1.25)
    private let oldEdge = LookOverStageView.line(.black.withAlphaComponent(0.75), width: 4.5)
    private let oldLine = LookOverStageView.line(.systemYellow, width: 2.5)
    private let markedEdge = LookOverStageView.line(.white, width: 5)
    private let markedLine = LookOverStageView.line(.clear, width: 3)
    private var state: LookOverStageState?
    private var viewport: StageViewport?
    private var flight: Task<Void, Never>?
    private var flightTarget: StageViewport?
    /// The outlines on the photo at its own size; they are only scaled and moved from there.
    private var drawn = (holds: CGMutablePath() as CGPath, old: CGMutablePath() as CGPath, marked: CGMutablePath() as CGPath)

    init() {
        super.init(frame: .zero)
        clipsToBounds = true
        photoView.contentMode = .scaleToFill
        addSubview(photoView)
        oldLine.lineDashPattern = [8, 6]
        [holdsEdge, holdsLine, oldEdge, oldLine, markedEdge, markedLine].forEach { layer.addSublayer($0) }
        isAccessibilityElement = true
        accessibilityTraits = .allowsDirectInteraction
        accessibilityLabel = "The wall now"
        accessibilityIdentifier = "lookover-stage"
        addGestures()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("not used")
    }

    func show(_ photo: UIImage, _ next: LookOverStageState) {
        let old = state
        if photoView.image !== photo {
            stopFlight()
            photoView.image = photo
            viewport = nil
        }
        state = next
        draw(next)
        guard viewport != nil else {
            setNeedsLayout()
            return
        }
        viewport?.obscuredBottom = next.obscuredBottom
        follow()
        if next.findingId != old?.findingId {
            fly(to: opening(next))
        } else if next.obscuredBottom > 0, next.obscuredBottom != old?.obscuredBottom {
            bringMarkedIntoSight()
        } else if next.obscuredBottom < old?.obscuredBottom ?? 0, let shown = viewport {
            fly(to: shown.covering())
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0, let state, photoView.image != nil else {
            return
        }
        if viewport == nil {
            viewport = opening(state)
        } else if viewport?.view != bounds.size {
            viewport?.resize(to: bounds.size)
            // A flight under way was meant for the old size.
            if var target = flightTarget {
                target.resize(to: bounds.size)
                fly(to: target)
            }
        }
        follow()
    }

    /// Where the hold was, about three times as close as the whole photo.
    private func opening(_ state: LookOverStageState) -> StageViewport {
        var next = StageViewport(photo: photoView.image?.size ?? bounds.size, view: bounds.size)
        next.zoom(to: 3, about: CGPoint(x: bounds.midX, y: bounds.midY))
        next.obscuredBottom = state.obscuredBottom
        return next.flying(to: state.focus, small: 0)
    }

    /// What was tapped stays above the question's card.
    private func bringMarkedIntoSight() {
        // On the way somewhere already: from where that ends, not from a spot in between.
        guard let marked = state?.marked, var from = flightTarget ?? viewport else {
            return
        }
        from.obscuredBottom = state?.obscuredBottom ?? 0
        let box = marked.path(in: from.photo).boundingRect
        let shares = box.applying(CGAffineTransform(scaleX: 1 / from.photo.width, y: 1 / from.photo.height))
        let onScreen = box.applying(CGAffineTransform(scaleX: from.size.width / from.photo.width, y: from.size.height / from.photo.height))
            .offsetBy(dx: from.origin.x, dy: from.origin.y)
        let visible = CGRect(x: 0, y: 0, width: from.view.width, height: max(from.view.height - from.obscuredBottom, 1))
        if !visible.contains(onScreen) {
            fly(to: from.flying(to: shares, small: 0))
        }
    }

    private func draw(_ state: LookOverStageState) {
        let size = photoView.image?.size ?? .zero
        let holds = CGMutablePath()
        for hold in state.holds {
            holds.addPath(hold.path(in: size).cgPath)
        }
        drawn = (holds, state.old?.path(in: size).cgPath ?? CGMutablePath(), state.marked?.path(in: size).cgPath ?? CGMutablePath())
    }

    /// Puts the photo and every outline where the viewport says.
    private func follow() {
        guard let viewport, viewport.photo.width > 0, viewport.photo.height > 0 else {
            return
        }
        var transform = CGAffineTransform(translationX: viewport.origin.x, y: viewport.origin.y)
            .scaledBy(x: viewport.size.width / viewport.photo.width, y: viewport.size.height / viewport.photo.height)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        photoView.frame = viewport.frame
        holdsEdge.path = drawn.holds.copy(using: &transform)
        holdsLine.path = holdsEdge.path
        oldEdge.path = drawn.old.copy(using: &transform)
        oldLine.path = oldEdge.path
        markedEdge.path = drawn.marked.copy(using: &transform)
        markedLine.path = markedEdge.path
        markedLine.strokeColor = UIColor(Color.bwAccent).resolvedColor(with: traitCollection).cgColor
        CATransaction.commit()
    }

    private func stopFlight() {
        flight?.cancel()
        flight = nil
        flightTarget = nil
    }

    private func fly(to target: StageViewport) {
        stopFlight()
        guard let start = viewport, !UIAccessibility.isReduceMotionEnabled else {
            viewport = target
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
        }
    }

    private func addGestures() {
        let pan = UIPanGestureRecognizer(target: self, action: #selector(panned))
        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched))
        let tap = UITapGestureRecognizer(target: self, action: #selector(tappedOnce))
        let double = UITapGestureRecognizer(target: self, action: #selector(tappedTwice))
        double.numberOfTapsRequired = 2
        tap.require(toFail: double)
        [pan, pinch, tap, double].forEach { addGestureRecognizer($0) }
    }

    @objc private func panned(_ pan: UIPanGestureRecognizer) {
        if pan.state == .began {
            stopFlight()
            moved()
        }
        viewport?.pan(by: pan.translation(in: self))
        pan.setTranslation(.zero, in: self)
        follow()
    }

    @objc private func pinched(_ pinch: UIPinchGestureRecognizer) {
        if pinch.state == .began {
            stopFlight()
            moved()
        }
        if var zoomed = viewport {
            zoomed.zoom(to: zoomed.zoom * pinch.scale, about: pinch.location(in: self))
            viewport = zoomed
        }
        pinch.scale = 1
        follow()
    }

    @objc private func tappedOnce(_ tap: UITapGestureRecognizer) {
        if let viewport {
            tapped(viewport.normalized(tap.location(in: self)))
        }
    }

    @objc private func tappedTwice(_ tap: UITapGestureRecognizer) {
        guard var closer = viewport else {
            return
        }
        moved()
        closer.zoom(to: closer.zoom * 2.2, about: tap.location(in: self))
        fly(to: closer)
    }

    private static func line(_ color: UIColor, width: CGFloat) -> CAShapeLayer {
        let layer = CAShapeLayer()
        layer.fillColor = nil
        layer.strokeColor = color.cgColor
        layer.lineWidth = width
        layer.lineJoin = .round
        return layer
    }
}
