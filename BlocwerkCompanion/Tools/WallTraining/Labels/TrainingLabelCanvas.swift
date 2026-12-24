import SwiftUI

/// The training photo with its labels: holds outlined (the picked one in the accent, detections not checked yet dashed)
/// and areas shaded by kind. On the Holds tab a tap picks a hold (or, while adding, puts one there) and a drag moves the
/// picked hold; on the Areas tab a drag draws a box. Pinch to zoom; a drag pans only while zoomed out of the way.
struct TrainingLabelCanvas: View {
    let model: TrainingLabelModel
    let tab: TrainingEditorTab

    @State private var photo: UIImage?
    @State private var zoom: CGFloat = 1
    @State private var dragStart: CGPoint?
    @State private var drawing: (TrainingAreaPoint, TrainingAreaPoint)?

    var body: some View {
        Group {
            if let photo {
                ZoomableArea(aspect: photo.size.width / max(photo.size.height, 1), zoom: $zoom, locksPan: tab == .areas || model.selectedId != nil) { size in
                    Image(uiImage: photo).resizable().overlay { overlay(in: size) }
                }
            } else {
                BWLoadingText()
            }
        }
        .clipShape(.rect(cornerRadius: BWRadius.card))
        .task(id: model.projectId) {
            photo = (try? await model.service.preview(model.projectId)).flatMap(UIImage.init(data:))
        }
    }

    private func overlay(in size: CGSize) -> some View {
        let unchecked = Set(model.draft?.unchecked ?? [])
        return Canvas { context, _ in
            for area in model.areas {
                let path = Self.path(area.points, in: size)
                let color = Self.color(area.kind)
                context.fill(path, with: .color(color.opacity(0.18)))
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 1.5, dash: area.needsCheck ? [4, 3] : []))
            }
            if case let (a, b)? = drawing {
                let box = TrainingLabelArea.box(model.drawKind, reason: model.drawReason, from: a, to: b)
                context.stroke(Self.path(box.points, in: size), with: .color(Self.color(model.drawKind)), lineWidth: 2)
            }
            for hold in model.holds {
                let path = Self.path(hold, in: size)
                let picked = hold.id == model.selectedId
                let stroke = picked ? Color.bwAccent : HoldPalette.stroke(hold.color)
                context.fill(path, with: .color(HoldPalette.fill(hold.color, alpha: picked ? 0.35 : 0.15)))
                context.stroke(path, with: .color(stroke), style: StrokeStyle(lineWidth: picked ? 3 : 1.5, dash: unchecked.contains(hold.id) ? [5, 3] : []))
            }
        }
        .contentShape(.rect)
        .gesture(SpatialTapGesture().onEnded { tap($0.location, in: size) })
        .gesture(drag(in: size))
        .accessibilityLabel(tab == .holds ? "Training photo with \(model.holds.count) holds" : "Training photo: drag to draw a box")
        .accessibilityAddTraits(.allowsDirectInteraction)
    }

    private func tap(_ point: CGPoint, in size: CGSize) {
        guard tab == .holds, model.mayEdit else {
            return
        }
        let spot = Self.fraction(point, in: size)
        if model.isAdding {
            model.add(x: spot.x, y: spot.y)
        } else {
            model.selectedId = model.hold(atX: spot.x, y: spot.y)?.id
        }
    }

    /// Holds tab: moves the picked hold when the drag starts on it. Areas tab: draws a box. Any other drag is the page's.
    private func drag(in size: CGSize) -> GatedDragGesture {
        GatedDragGesture(
            mayBegin: { start in
                guard model.mayEdit else {
                    return false
                }
                let spot = Self.fraction(start, in: size)
                return tab == .areas || model.selected?.contains(x: spot.x, y: spot.y, slack: 1.6) == true
            },
            changed: { start, now in
                guard model.mayEdit else {
                    return
                }
                if tab == .areas {
                    drawing = (Self.fraction(start, in: size), Self.fraction(now, in: size))
                } else {
                    move(by: CGSize(width: now.x - start.x, height: now.y - start.y), in: size)
                }
            },
            ended: { finished in
                if finished, case let (a, b)? = drawing {
                    if model.mayEdit {
                        model.addArea(from: a, to: b)
                    } else {
                        model.failure = TrainingText.boxDuringSave
                    }
                }
                drawing = nil
                dragStart = nil
            })
    }

    private func move(by translation: CGSize, in size: CGSize) {
        guard let picked = model.selected else {
            return
        }
        let origin = dragStart ?? CGPoint(x: picked.x, y: picked.y)
        dragStart = origin
        model.change(picked.id) {
            $0.x = min(max(origin.x + translation.width / max(size.width, 1), 0), 1)
            $0.y = min(max(origin.y + translation.height / max(size.height, 1), 0), 1)
        }
    }

    static func color(_ kind: TrainingAreaKind) -> Color {
        switch kind {
        case .volume: .bwInfoText
        case .ignore: .bwTextSecondary
        case .checked: .bwSuccessText
        }
    }

    /// A spot on the drawn photo as fractions of it, and back: labels are stored in fractions of the photo.
    static func fraction(_ point: CGPoint, in size: CGSize) -> TrainingAreaPoint {
        TrainingAreaPoint(x: point.x / max(size.width, 1), y: point.y / max(size.height, 1))
    }

    static func point(_ fraction: TrainingAreaPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: fraction.x * size.width, y: fraction.y * size.height)
    }

    static func path(_ points: [TrainingAreaPoint], in size: CGSize) -> Path {
        var path = Path()
        path.addLines(points.map { point($0, in: size) })
        path.closeSubpath()
        return path
    }

    /// The hold's outline when it has one, else its circle (an ellipse on a photo that is not square).
    static func path(_ hold: TrainingLabelHold, in size: CGSize) -> Path {
        let centre = CGPoint(x: hold.x * size.width, y: hold.y * size.height)
        if let outline = hold.shape, outline.count >= 3 {
            var path = Path()
            path.addLines(outline.map { CGPoint(x: centre.x + $0.dx * size.width, y: centre.y + $0.dy * size.height) })
            path.closeSubpath()
            return path
        }
        let half = CGSize(width: hold.radius * size.width, height: hold.radius * size.height)
        return Path(ellipseIn: CGRect(x: centre.x - half.width, y: centre.y - half.height, width: half.width * 2, height: half.height * 2))
    }
}
