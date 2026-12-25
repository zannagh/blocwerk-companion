import CoreGraphics
import UIKit

/// The numbers of the heat map: how many boulders use each hold, on a small round disc at the hold. By the web's rules
/// (`heat-numbers.js`): a disc has the same size at every zoom, the busiest hold goes first, and a number that would
/// touch another is left out until one zooms in. Which ones fit is decided for the whole photo at a zoom, so panning
/// changes none of them.
struct HeatNumbers: Equatable {
    struct Disc: Equatable {
        let center: CGPoint
        let radius: CGFloat
        let count: Int
    }

    /// From this zoom on, a double tap's, the numbers show without being asked for.
    static let zoom: CGFloat = 2.5
    static let font = UIFont.systemFont(ofSize: 13, weight: .bold)
    private static let smallest: CGFloat = 10
    private static let gap: CGFloat = 2

    let discs: [Disc]

    init(holds: [HoldsDocumentHold], counts: [UUID: Int], size: CGSize, width: (Int) -> CGFloat = Self.width) {
        let used = holds.compactMap { hold in counts[hold.id].map { (hold: hold, count: $0) } }.filter { $0.count > 0 }
        var widths: [Int: CGFloat] = [:]
        var placed: [Disc] = []
        for (hold, count) in used.sorted(by: { ($0.count, $0.hold.radius) > ($1.count, $1.hold.radius) }) {
            let wide = widths[count] ?? width(count)
            widths[count] = wide
            let radius = max(Self.smallest, wide / 2 + 4)
            // To the upper right of the hold, and whole at the photo's edge.
            let center = CGPoint(
                x: Self.inside((hold.x + hold.radius * 0.85) * size.width, radius, size.width),
                y: Self.inside((hold.y - hold.radius * 0.85) * size.height, radius, size.height))
            if !placed.contains(where: { hypot($0.center.x - center.x, $0.center.y - center.y) < $0.radius + radius + Self.gap }) {
                placed.append(Disc(center: center, radius: radius, count: count))
            }
        }
        discs = placed
    }

    private static func inside(_ at: CGFloat, _ radius: CGFloat, _ length: CGFloat) -> CGFloat {
        min(max(at, radius + 1), length - radius - 1)
    }

    private static func width(_ count: Int) -> CGFloat {
        ("\(count)" as NSString).size(withAttributes: [.font: font]).width
    }
}
