import SwiftUI

/// The panel photo with its holds outlined: a tap picks the hold under it (or, while adding, puts a new one there), and
/// the picked hold is dragged to move it. Outlines are normalised per axis, as the wall view draws them.
struct HoldEditorCanvas: View {
    let wallId: UUID
    let sha: String?
    let model: HoldEditorModel
    @Binding var isAdding: Bool
    var tools: HoldToolsModel?

    @State private var dragStart: CGPoint?

    var body: some View {
        WallPhoto(wallId: wallId, sha: sha, widths: WallPhotoWidths.zoomed + WallPhotoWidths.card) { photo in
            Image(uiImage: photo)
                .resizable()
                .scaledToFit()
                .overlay { GeometryReader { geo in overlay(in: geo.size) } }
        }
        .accessibilityElement(children: .contain)
    }

    private func overlay(in size: CGSize) -> some View {
        Canvas { context, _ in
            for hold in model.holds {
                let path = HoldOutline.path(hold, in: size)
                let selected = hold.id == model.selectedId
                let marked = model.marked.contains(hold.id)
                let stroke = selected ? Color.bwAccent : marked ? .orange : HoldPalette.rgb(HoldPalette.color(hold.color).strokeHex)
                context.fill(path, with: .color(HoldPalette.fill(hold.color, alpha: selected ? 0.35 : 0.2)))
                context.stroke(path, with: .color(stroke), style: StrokeStyle(lineWidth: selected ? 3 : 1.5, dash: hold.isNew ? [5, 3] : []))
            }
            if let tools {
                HoldToolsDrawing.draw(tools.step, in: &context, size: size)
            }
        }
        .contentShape(.rect)
        .gesture(SpatialTapGesture().onEnded { tap($0.location, in: size) })
        .simultaneousGesture(drag(in: size))
        .accessibilityLabel(isAdding ? "Panel photo: tap where the new hold is" : "Panel photo with \(model.holds.count) holds")
        .accessibilityAddTraits(.allowsDirectInteraction)
    }

    private func tap(_ point: CGPoint, in size: CGSize) {
        let x = point.x / max(size.width, 1)
        let y = point.y / max(size.height, 1)
        if let tools, case .pickingSecond = tools.step {
            if let second = hold(at: point, in: size) {
                Task { await tools.pickSecond(second.id) }
            }
            return
        }
        // A merge or split preview stands: picking another hold would leave it behind.
        if let tools, tools.step != .idle {
            return
        }
        if isAdding {
            model.add(x: x, y: y)
            isAdding = false
            return
        }
        model.selectedId = hold(at: point, in: size)?.id
    }

    private func hold(at point: CGPoint, in size: CGSize) -> EditedHold? {
        HoldHitTest.hold(at: point, in: model.holds, viewport: StageViewport(photo: size, view: size))
    }

    /// Moves the picked hold with the finger; a drag that does not start on it does nothing.
    private func drag(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                if let tools, case .drawing = tools.step {
                    tools.draw(NormalizedPoint(x: value.location.x / max(size.width, 1), y: value.location.y / max(size.height, 1)))
                    return
                }
                if let tools, tools.step != .idle {
                    return
                }
                guard let selected = model.selected else {
                    return
                }
                if dragStart == nil {
                    let x = value.startLocation.x / max(size.width, 1)
                    let y = value.startLocation.y / max(size.height, 1)
                    guard selected.contains(x: x, y: y, slack: 1.6) else {
                        return
                    }
                    dragStart = CGPoint(x: selected.x, y: selected.y)
                    model.beginStep()
                }
                guard let start = dragStart else {
                    return
                }
                let x = start.x + value.translation.width / max(size.width, 1)
                let y = start.y + value.translation.height / max(size.height, 1)
                model.change(selected.id) {
                    $0.x = min(max(x, 0), 1)
                    $0.y = min(max(y, 0), 1)
                }
            }
            .onEnded { _ in
                dragStart = nil
                model.endStep()
                if let tools, case .drawing = tools.step {
                    Task { await tools.endStroke() }
                }
            }
    }
}
