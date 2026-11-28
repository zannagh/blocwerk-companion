import CoreGraphics
import SwiftUI

/// A hold's outline in a drawn image of `size`: its polygon (with pocket holes), a square for a foot without one,
/// else an ellipse. The document's space is normalised per axis, so a circle on a wide photo is an ellipse, as the
/// web app's overlay draws it.
enum HoldOutline {
    static func path(for hold: HoldsDocumentHold, in size: CGSize, smooth: Bool = false) -> Path {
        let centre = CGPoint(x: hold.x * size.width, y: hold.y * size.height)
        if let outer = hold.shape, outer.count >= 3 {
            var path = ring(smooth ? chaikin(outer) : outer, centre: centre, size: size)
            for hole in hold.holes ?? [] where hole.count >= 3 {
                path.addPath(ring(smooth ? chaikin(hole) : hole, centre: centre, size: size))
            }
            return path
        }
        let half = CGSize(width: hold.radius * size.width, height: hold.radius * size.height)
        let box = CGRect(
            x: centre.x - half.width, y: centre.y - half.height, width: half.width * 2, height: half.height * 2)
        if hold.isFoot {
            return Path(roundedRect: box, cornerRadius: 0.003 * min(size.width, size.height))
        }
        return Path(ellipseIn: box)
    }

    /// Two passes of corner cutting (Chaikin), as the web app smooths a boulder's outlines.
    static func chaikin(_ ring: [DocumentPoint], passes: Int = 2) -> [DocumentPoint] {
        guard ring.count >= 3 else {
            return ring
        }
        var current = ring
        for _ in 0..<passes {
            var next: [DocumentPoint] = []
            next.reserveCapacity(current.count * 2)
            for index in current.indices {
                let a = current[index]
                let b = current[(index + 1) % current.count]
                next.append(DocumentPoint(dx: 0.75 * a.dx + 0.25 * b.dx, dy: 0.75 * a.dy + 0.25 * b.dy))
                next.append(DocumentPoint(dx: 0.25 * a.dx + 0.75 * b.dx, dy: 0.25 * a.dy + 0.75 * b.dy))
            }
            current = next
        }
        return current
    }

    private static func ring(_ points: [DocumentPoint], centre: CGPoint, size: CGSize) -> Path {
        var path = Path()
        path.addLines(points.map {
            CGPoint(x: centre.x + $0.dx * size.width, y: centre.y + $0.dy * size.height)
        })
        path.closeSubpath()
        return path
    }
}
