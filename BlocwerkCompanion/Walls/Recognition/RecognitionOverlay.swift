import SwiftUI

/// The two layers over the photo: what is finished below, drawn now and then, and what moves above.
struct RecognitionOverlay: View {
    let model: RecognitionLiveModel
    let size: CGSize

    var body: some View {
        ZStack {
            RecognitionKeptLayer(kept: model.kept, size: size).equatable()
            Canvas { context, _ in
                search(context)
                holds(context)
                closing(context)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func holds(_ context: GraphicsContext) {
        let painter = RecognitionPainter(layout: model.kept.layout, size: size)
        let motion = model.show.motion
        var boxes = Path()
        var waiting: [RecognitionHold] = []
        for hold in model.show.holds {
            let reached = motion.level(of: hold.id)
            if let step = motion.steps[hold.id]?.first, model.now >= step.start {
                painter.moving(context, hold, towards: step.level, share: step.share(at: model.now))
            } else if reached == .box {
                boxes.addPath(RecognitionInk.corners(painter.box(hold.box), length: 9))
            }
            // Finished since the lower layer was last drawn: shown here until it takes over.
            if reached >= .outline, reached > model.kept.levels[hold.id] ?? .hidden {
                waiting.append(hold)
            }
        }
        RecognitionInk.cased(context, boxes, width: 2.1, color: .white)
        painter.settled(context, waiting, levels: motion.reached)
        if let id = model.tapped, let hold = model.show[id], motion.level(of: id) >= .pull {
            painter.pull(context, hold, arrow: model.kept.layout.fullArrow(hold), share: 1)
        }
    }

    /// What is not searched yet lies in shade; a frame marks the part in work, with a line running through it.
    private func search(_ context: GraphicsContext) {
        let show = model.show
        guard show.isSearching, let area = show.searched.last else {
            return
        }
        let painter = RecognitionPainter(layout: model.kept.layout, size: size)
        var shade = Path(CGRect(origin: .zero, size: size))
        for done in show.searched {
            shade = shade.subtracting(Path(painter.box(done)))
        }
        context.fill(shade, with: .color(RecognitionInk.dark.opacity(0.44)))
        let frame = painter.box(area).insetBy(dx: 4, dy: 4)
        let share = (model.now - model.searchedSince).truncatingRemainder(dividingBy: RecognitionLiveModel.sweep)
            / RecognitionLiveModel.sweep
        context.fill(
            Path(CGRect(x: frame.minX + frame.width * share, y: frame.minY, width: 1.5, height: frame.height)),
            with: .color(.white))
        RecognitionInk.cased(context, RecognitionInk.corners(frame, length: 17), width: 3, color: RecognitionInk.lead)
    }

    /// Brackets round the whole photo once all is there.
    private func closing(_ context: GraphicsContext) {
        guard model.show.isSettled, !model.show.holds.isEmpty, !model.show.isStill else {
            return
        }
        let box = CGRect(origin: .zero, size: size).insetBy(dx: 9, dy: 9)
        RecognitionInk.cased(context, RecognitionInk.corners(box, length: 30), width: 3, color: .white)
    }
}

private struct RecognitionKeptLayer: View, Equatable {
    let kept: RecognitionKept
    let size: CGSize

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.kept == rhs.kept && lhs.size == rhs.size
    }

    var body: some View {
        Canvas { context, _ in
            RecognitionPainter(layout: kept.layout, size: size).settled(context, kept.holds, levels: kept.levels)
        }
    }
}
