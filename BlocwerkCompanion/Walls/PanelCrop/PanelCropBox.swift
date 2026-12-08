import SwiftUI

/// The crop box over the photo: the outside dimmed, the holds it would cut drawn red, its corners and body dragged.
/// For VoiceOver each edge is adjustable in steps of 2 % of the photo.
struct PanelCropBox: View {
    @Binding var rect: PanelCropRect
    let holds: [EditedHold]
    let cut: Set<UUID>

    @State private var dragStart: PanelCropRect?

    var body: some View {
        GeometryReader { geo in
            let box = frame(in: geo.size)
            ZStack(alignment: .topLeading) {
                Path { path in
                    path.addRect(CGRect(origin: .zero, size: geo.size))
                    path.addRect(box)
                }
                .fill(.black.opacity(0.5), style: FillStyle(eoFill: true))
                holdMarks(in: geo.size)
                Rectangle().strokeBorder(.white, lineWidth: 2)
                    .frame(width: box.width, height: box.height)
                    .offset(x: box.minX, y: box.minY)
                    .contentShape(.rect)
                    .gesture(drag(in: geo.size) { start, dx, dy in
                        PanelCropGeometry.moved(start, dx: dx, dy: dy)
                    })
                    .accessibilityHidden(true)
                ForEach(PanelCropCorner.allCases, id: \.self) { corner in
                    handle(corner, box: box, size: geo.size)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func holdMarks(in size: CGSize) -> some View {
        Canvas { context, _ in
            for hold in holds {
                let r = max(hold.radius, 0.008)
                let box = CGRect(x: (hold.x - r) * size.width, y: (hold.y - r) * size.height, width: 2 * r * size.width, height: 2 * r * size.height)
                context.stroke(Path(ellipseIn: box), with: .color(cut.contains(hold.id) ? .red : .white.opacity(0.7)), lineWidth: 1.5)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func handle(_ corner: PanelCropCorner, box: CGRect, size: CGSize) -> some View {
        let point = corner.point(in: box)
        return Circle()
            .fill(.white)
            .frame(width: 22, height: 22)
            .shadow(radius: 2)
            .frame(width: 44, height: 44)
            .contentShape(.rect)
            .position(point)
            .gesture(drag(in: size) { start, dx, dy in PanelCropGeometry.resized(start, corner: corner, dx: dx, dy: dy) })
            .accessibilityElement()
            .accessibilityLabel(corner.label)
            .accessibilityAdjustableAction { direction in
                // Up grows the crop towards the corner, down shrinks it.
                let step = direction == .increment ? 0.02 : -0.02
                rect = PanelCropGeometry.resized(
                    rect, corner: corner, dx: corner.movesLeft ? -step : step, dy: corner.movesTop ? -step : step)
            }
    }

    private func drag(in size: CGSize, apply: @escaping (PanelCropRect, Double, Double) -> PanelCropRect) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                let start = dragStart ?? rect
                dragStart = start
                rect = apply(start, value.translation.width / max(size.width, 1), value.translation.height / max(size.height, 1))
            }
            .onEnded { _ in dragStart = nil }
    }

    private func frame(in size: CGSize) -> CGRect {
        CGRect(x: rect.left * size.width, y: rect.top * size.height, width: rect.width * size.width, height: rect.height * size.height)
    }
}
