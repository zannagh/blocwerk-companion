import SwiftUI
import UIKit

/// How a kind of change looks on the photo and on its chip: a colour, a kind of line and a sign, so colour is never
/// alone. The same as in the web's editor. The photo is dark in both themes, so the colours do not change with them.
struct HoldChangeLook {
    static let signSize: CGFloat = 17
    /// The thin edge around lines and signs, so they are seen on any photo.
    static let edge = UIColor(red: 10 / 255, green: 10 / 255, blue: 20 / 255, alpha: 0.85)
    /// What lies over the photo beside the bright holds.
    static let dark = UIColor(white: 0, alpha: 0.62)

    let name: String
    let color: UIColor
    let dash: [CGFloat]
    /// In a square of 24: plus, arrow, wave, question mark.
    let sign: Path

    init(_ kind: PanelHoldChange.Kind) {
        switch kind {
        case .new:
            (name, color, dash, sign) = ("New", Self.rgb(0x4B, 0xE3, 0x94), [], Self.plus)
        case .moved:
            (name, color, dash, sign) = ("Moved", Self.rgb(0x7C, 0xBC, 0xFF), [7, 3], Self.arrow)
        case .changed:
            (name, color, dash, sign) = ("Changed", Self.rgb(0xFF, 0xC9, 0x4D), [2, 3], Self.wave)
        case .notFound:
            (name, color, dash, sign) = ("Not found", .white, [2, 4], Self.question)
        }
    }

    private static func rgb(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> UIColor {
        UIColor(red: red / 255, green: green / 255, blue: blue / 255, alpha: 1)
    }

    private static let plus = Path { path in
        path.addLines([CGPoint(x: 12, y: 5), CGPoint(x: 12, y: 19)])
        path.addLines([CGPoint(x: 5, y: 12), CGPoint(x: 19, y: 12)])
    }

    private static let arrow = Path { path in
        path.addLines([CGPoint(x: 4, y: 12), CGPoint(x: 19, y: 12)])
        path.addLines([CGPoint(x: 13, y: 6), CGPoint(x: 19, y: 12), CGPoint(x: 13, y: 18)])
    }

    private static let wave = Path { path in
        path.move(to: CGPoint(x: 3, y: 14))
        path.addCurve(to: CGPoint(x: 12, y: 12), control1: CGPoint(x: 6, y: 6), control2: CGPoint(x: 9, y: 6))
        path.addCurve(to: CGPoint(x: 21, y: 10), control1: CGPoint(x: 15, y: 18), control2: CGPoint(x: 18, y: 18))
    }

    private static let question = Path { path in
        path.addArc(center: CGPoint(x: 12, y: 9), radius: 4, startAngle: .degrees(180), endAngle: .degrees(68), clockwise: false)
        path.addQuadCurve(to: CGPoint(x: 12, y: 15), control: CGPoint(x: 12, y: 13.4))
        path.addLines([CGPoint(x: 12, y: 19.5), CGPoint(x: 12, y: 19.6)])
    }
}
