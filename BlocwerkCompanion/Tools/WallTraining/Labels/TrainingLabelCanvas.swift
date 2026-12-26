import SwiftUI

/// The training photo with its labels: holds outlined (detections not checked yet dashed) and areas shaded by kind. Holds
/// are changed in the hold editor; on the Areas tab a drag draws a box. Pinch to zoom.
struct TrainingLabelCanvas: View {
    let model: TrainingLabelModel
    let tab: TrainingEditorTab

    @State private var photo: UIImage?
    @State private var zoom: CGFloat = 1
    @State private var drawing: (TrainingAreaPoint, TrainingAreaPoint)?

    var body: some View {
        Group {
            if let photo {
                ZoomableArea(aspect: photo.size.width / max(photo.size.height, 1), zoom: $zoom, locksPan: tab == .areas) { size in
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
                context.fill(path, with: .color(HoldPalette.fill(hold.color, alpha: 0.15)))
                let style = StrokeStyle(lineWidth: 1.5, dash: unchecked.contains(hold.id) ? [5, 3] : [])
                context.stroke(path, with: .color(HoldPalette.stroke(hold.color)), style: style)
            }
        }
        .contentShape(.rect)
        .gesture(drag(in: size))
        .accessibilityLabel(tab == .holds ? "Training photo with \(model.holds.count) holds" : "Training photo: drag to draw a box")
        .accessibilityAddTraits(tab == .areas ? .allowsDirectInteraction : [])
    }

    /// Areas tab: draws a box. On the Holds tab every drag is the page's.
    private func drag(in size: CGSize) -> GatedDragGesture {
        GatedDragGesture(
            mayBegin: { _ in tab == .areas && model.mayEdit },
            changed: { start, now in
                if model.mayEdit {
                    drawing = (Self.fraction(start, in: size), Self.fraction(now, in: size))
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
            })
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
