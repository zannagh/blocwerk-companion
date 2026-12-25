import SwiftUI

/// The usage colours over a panel photo: the photo goes dark and each used hold has its step's colour. One canvas for the
/// part in sight, drawn as the editor draws its highlights.
struct PanelUsageLayer: View {
    let holds: [HoldsDocumentHold]
    let counts: [UUID: Int]
    let size: CGSize
    /// Told to the legend.
    @Binding var drawsUnused: Bool

    @Environment(\.zoomViewport) private var viewport
    @State private var unit: [HoldHighlightMark] = []

    var body: some View {
        let seen = CGRect(
            x: viewport.visible.minX * size.width, y: viewport.visible.minY * size.height,
            width: viewport.visible.width * size.width, height: viewport.visible.height * size.height
        ).intersection(CGRect(origin: .zero, size: size))
        let parts = WallUsageMarks.parts(unit, size: size, seen: seen)
        Canvas { context, canvas in
            context.withCGContext { graphics in
                // The numbers are UIKit text, which draws into the current context.
                UIGraphicsPushContext(graphics)
                let area = CGRect(origin: .zero, size: canvas)
                HoldHighlightDrawing.draw(
                    parts.marked, photo: area, in: graphics, rect: area, numbersFrom: WallUsageMarks.numbersFrom)
                HoldHighlightDrawing.dots(parts.dots, in: graphics)
                UIGraphicsPopContext()
            }
        }
        .frame(width: seen.width, height: seen.height)
        .position(x: seen.midX, y: seen.midY)
        .onChange(of: holds, initial: true) { unit = WallUsageMarks.unit(holds, counts: counts) }
        .onChange(of: counts) { unit = WallUsageMarks.unit(holds, counts: counts) }
        .onChange(of: WallUsageMarks.drawsUnused(unit, size: size), initial: true) { _, draws in drawsUnused = draws }
    }
}
