import SwiftUI

/// The heat map's numbers over the photo, laid out at the photo's size. Only the discs in sight are drawn.
struct HeatNumbersLayer: View {
    let holds: [HoldsDocumentHold]
    let counts: [UUID: Int]
    /// Asked for with the # button; close up they show without it.
    let isOn: Bool
    let size: CGSize

    @Environment(\.zoomViewport) private var viewport

    var body: some View {
        if isOn || viewport.zoom >= HeatNumbers.zoom - 0.01 {
            let seen = CGRect(
                x: viewport.visible.minX * size.width, y: viewport.visible.minY * size.height,
                width: viewport.visible.width * size.width, height: viewport.visible.height * size.height)
            let discs = HeatNumbers(holds: holds, counts: counts, size: size).discs.filter {
                seen.insetBy(dx: -$0.radius - 1, dy: -$0.radius - 1).contains($0.center)
            }
            Canvas { context, _ in
                for disc in discs {
                    Self.draw(disc, in: context, from: seen.origin)
                }
            }
            .frame(width: seen.width, height: seen.height)
            .position(x: seen.midX, y: seen.midY)
        }
    }

    private static func draw(_ disc: HeatNumbers.Disc, in context: GraphicsContext, from origin: CGPoint) {
        let center = CGPoint(x: disc.center.x - origin.x, y: disc.center.y - origin.y)
        let circle = Path(ellipseIn: CGRect(
            x: center.x - disc.radius, y: center.y - disc.radius, width: 2 * disc.radius, height: 2 * disc.radius))
        context.fill(circle, with: .color(Color(red: 28 / 255, green: 28 / 255, blue: 36 / 255)))
        context.stroke(circle, with: .color(.white), lineWidth: 1.5)
        context.draw(Text(verbatim: "\(disc.count)").font(Font(HeatNumbers.font)).foregroundStyle(.white), at: center)
    }
}
