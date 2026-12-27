import SwiftUI

/// A boulder's dot, as the website's `drawDot`: one that is done is dimmed and checked, a pale one has a dashed rim.
extension GymMapPainter {
    private static let darkInk = Color(red: 0.08, green: 0.08, blue: 0.12)

    func dot(_ dot: GymMapDot, in context: GraphicsContext) {
        let at = viewport.screen(dot.at)
        let radius = dotRadius(dot)
        let fills = fills(of: dot, isDark: context.environment.colorScheme == .dark)
        for (index, fill) in fills.enumerated() {
            let turn = 360 / Double(fills.count)
            let slice = Path { path in
                if fills.count > 1 {
                    path.move(to: at)
                }
                path.addArc(
                    center: at, radius: radius, startAngle: .degrees(Double(index) * turn - 90),
                    endAngle: .degrees(Double(index + 1) * turn - 90), clockwise: false)
            }
            context.fill(slice, with: .color(HoldPalette.rgb(fill)))
        }
        let rim = Path(ellipseIn: CGRect(x: at.x - radius, y: at.y - radius, width: radius * 2, height: radius * 2))
        let rimWidth = min(1.6, radius * 0.35)
        if dot.isPale, radius >= GymMapDot.worded {
            context.stroke(rim, with: .color(.bwTextHeading), style: StrokeStyle(lineWidth: rimWidth, dash: [3, 3]))
        } else {
            stroke(rim, .bwTextHeading, rimWidth, in: context)
        }
        guard radius >= GymMapDot.worded else {
            return
        }
        let isSeveral = fills.count > 1
        let ink: Color = isSeveral || GymMapDot.takesWhiteLetters(on: fills[0]) ? .white : Self.darkInk
        let grade = GymMapDot.showsGrade(scale: viewport.scale, isLarge: picture.hasLargeDots) ? dot.grade : nil
        if let grade {
            let raised = CGPoint(x: at.x, y: dot.checks > 0 ? at.y - 3 : at.y)
            letters(grade, ink: ink, isEdged: isSeveral, at: raised, in: context)
        }
        if dot.checks > 0 {
            let middle = CGPoint(x: at.x, y: grade == nil ? at.y : at.y + 7)
            let marks = checks(dot.checks, at: middle, radius: radius)
            if isSeveral {
                stroke(marks, Self.darkInk, 4, in: context)
            }
            stroke(marks, ink, 1.8, in: context)
        }
    }

    private func fills(of dot: GymMapDot, isDark: Bool) -> [UInt32] {
        let floor = isDark ? BWDynamicColor.mapFloor.dark : BWDynamicColor.mapFloor.light
        return dot.colors.map { key in
            let hex = HoldPalette.color(key).hex
            return dot.share < 1 ? GymMapDot.dimmed(hex, on: floor, share: dot.share) : hex
        }
    }

    private func letters(_ grade: String, ink: Color, isEdged: Bool, at: CGPoint, in context: GraphicsContext) {
        let font = Font(Self.font(size: grade.count > 2 ? 10 : 11.5, weight: 750))
        let text = { (color: Color) in Text(grade).font(font).foregroundStyle(color) }
        // No one colour stands out on four: a dark edge round the letters.
        if isEdged {
            for step in 0..<8 {
                let angle = Double(step) * .pi / 4
                context.draw(text(Self.darkInk), at: CGPoint(x: at.x + cos(angle) * 1.5, y: at.y + sin(angle) * 1.5))
            }
        }
        context.draw(text(ink), at: at)
    }

    /// `count` check marks side by side around `middle`.
    private func checks(_ count: Int, at middle: CGPoint, radius: CGFloat) -> Path {
        let (width, step) = (radius * 0.5, radius * 0.44)
        let left = middle.x - (width + CGFloat(count - 1) * step) / 2
        return Path { path in
            for index in 0..<count {
                let x = left + CGFloat(index) * step
                path.move(to: CGPoint(x: x, y: middle.y))
                path.addLine(to: CGPoint(x: x + width * 0.36, y: middle.y + width * 0.36))
                path.addLine(to: CGPoint(x: x + width, y: middle.y - width * 0.4))
            }
        }
    }
}
