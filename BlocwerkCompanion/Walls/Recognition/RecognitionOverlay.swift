import SwiftUI

/// The two layers over the photo: what is finished below, drawn now and then, and what moves above.
struct RecognitionOverlay: View {
    let model: RecognitionLiveModel
    let size: CGSize

    var body: some View {
        // Read here and not in the canvas: this is what makes it draw again.
        let (show, now, tapped) = (model.show, model.now, model.tapped)
        ZStack {
            RecognitionKeptLayer(kept: model.kept, size: size).equatable()
            Canvas { context, _ in
                if !show.isStill, !show.hasFailed {
                    RecognitionSearch(size: size, now: now, foundAt: show.foundAt).draw(context)
                }
                holds(context, show, now: now, tapped: tapped)
                closing(context, show, now: now)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func holds(_ context: GraphicsContext, _ show: RecognitionShow, now: Double, tapped: Int?) {
        let painter = RecognitionPainter(layout: model.layout, size: size)
        var boxes: [CGRect] = []
        var waiting: [RecognitionHold] = []
        var moving: [(hold: RecognitionHold, step: RecognitionMotion.Step)] = []
        for hold in show.holds {
            let reached = show.motion.level(of: hold.id)
            if let step = show.motion.steps[hold.id]?.first, now >= step.start {
                moving.append((hold, step))
            } else if reached == .box {
                boxes.append(hold.box)
            }
            // Finished since the lower layer was last drawn: shown here until it takes over.
            if reached >= .outline, reached > model.kept.levels[hold.id] ?? .hidden {
                waiting.append(hold)
            }
        }
        painter.boxes(context, boxes)
        RecognitionPicture(model.layout, holds: waiting, levels: show.motion.reached).draw(context, at: size)
        for (hold, step) in moving {
            painter.moving(context, hold, towards: step.level, share: step.share(at: now))
        }
        if let tapped, let hold = show[tapped], show.motion.level(of: tapped) >= .pull {
            painter.pull(context, hold, arrow: model.layout.fullArrow(hold), share: 1)
        }
    }

    /// Once all is there, a frame closes round the whole photo and goes.
    private func closing(_ context: GraphicsContext, _ show: RecognitionShow, now: Double) {
        guard let endedAt = show.endedAt, !show.isStill, show.total ?? 0 > 0, !show.hasFailed else {
            return
        }
        let share = min((now - endedAt) / RecognitionLiveModel.closing, 1)
        guard share < 1 else {
            return
        }
        let inset = 46 - 37 * RecognitionPainter.easeOut(share)
        var context = context
        context.opacity = share < 0.55 ? 1 : 1 - (share - 0.55) / 0.45
        let box = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)
        RecognitionInk.cased(context, RecognitionInk.corners(box, length: 30), width: 3, color: .white, edge: 0.6, scale: 1)
    }
}

private struct RecognitionKeptLayer: View, Equatable {
    let kept: RecognitionKept
    let size: CGSize

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.kept == rhs.kept && lhs.size == rhs.size
    }

    var body: some View {
        Canvas { context, _ in kept.picture.draw(context, at: size) }
    }
}
