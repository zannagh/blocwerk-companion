import SwiftUI

/// The sides the hold was seen from, as fields of a circle seen from the front. The field the camera is in has a rim.
struct CoverageDial: View {
    let coverage: HoldCoverage
    let current: HoldCoverage.Field?

    var body: some View {
        Canvas { context, size in
            let radius = min(size.width, size.height) / 2 - 2
            let middle = CGPoint(x: size.width / 2, y: size.height / 2)
            for field in HoldCoverage.all {
                let path = Self.path(of: field, middle: middle, radius: radius)
                context.fill(path, with: .color(coverage.seen.contains(field) ? .bwStepDone : .bwBgSurfaceAlt))
                context.stroke(path, with: .color(.bwBorder), lineWidth: 1)
            }
            if let current {
                context.stroke(
                    Self.path(of: current, middle: middle, radius: radius), with: .color(.bwAccent), lineWidth: 3)
            }
        }
        .frame(width: 104, height: 104)
        .accessibilityElement()
        .accessibilityLabel("Sides seen")
        .accessibilityValue("\(coverage.seen.count) of \(HoldCoverage.all.count)")
    }

    private static func path(of field: HoldCoverage.Field, middle: CGPoint, radius: CGFloat) -> Path {
        let rings = CGFloat(HoldCoverage.fieldsPerRing.count)
        let inner = radius * CGFloat(field.ring) / rings
        let outer = radius * CGFloat(field.ring + 1) / rings
        guard field.ring > 0 else {
            return Path(ellipseIn: CGRect(x: middle.x - outer, y: middle.y - outer, width: outer * 2, height: outer * 2))
        }
        // The first field is to the right; they go round against the clock, and the screen counts y downwards.
        let width = 360 / Double(HoldCoverage.fieldsPerRing[field.ring])
        let start = Angle.degrees(-(Double(field.index) + 0.5) * width)
        let end = Angle.degrees(-(Double(field.index) - 0.5) * width)
        var path = Path()
        path.addArc(center: middle, radius: outer, startAngle: start, endAngle: end, clockwise: false)
        path.addArc(center: middle, radius: inner, startAngle: end, endAngle: start, clockwise: true)
        path.closeSubpath()
        return path
    }
}
