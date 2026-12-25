import SwiftUI

/// The sign of a highlighted hold, in a square of 24.
enum HighlightSign: Sendable {
    case plus, arrow, wave, question, drop, fingers

    var path: Path {
        switch self {
        case .plus: Self.plusPath
        case .arrow: Self.arrowPath
        case .wave: Self.wavePath
        case .question: Self.questionPath
        case .drop: Self.dropPath
        case .fingers: Self.fingersPath
        }
    }

    private static let plusPath = Path { path in
        path.addLines([CGPoint(x: 12, y: 5), CGPoint(x: 12, y: 19)])
        path.addLines([CGPoint(x: 5, y: 12), CGPoint(x: 19, y: 12)])
    }

    private static let arrowPath = Path { path in
        path.addLines([CGPoint(x: 4, y: 12), CGPoint(x: 19, y: 12)])
        path.addLines([CGPoint(x: 13, y: 6), CGPoint(x: 19, y: 12), CGPoint(x: 13, y: 18)])
    }

    private static let wavePath = Path { path in
        path.move(to: CGPoint(x: 3, y: 14))
        path.addCurve(to: CGPoint(x: 12, y: 12), control1: CGPoint(x: 6, y: 6), control2: CGPoint(x: 9, y: 6))
        path.addCurve(to: CGPoint(x: 21, y: 10), control1: CGPoint(x: 15, y: 18), control2: CGPoint(x: 18, y: 18))
    }

    private static let questionPath = Path { path in
        path.addArc(center: CGPoint(x: 12, y: 9), radius: 4, startAngle: .degrees(180), endAngle: .degrees(68), clockwise: false)
        path.addQuadCurve(to: CGPoint(x: 12, y: 15), control: CGPoint(x: 12, y: 13.4))
        path.addLines([CGPoint(x: 12, y: 19.5), CGPoint(x: 12, y: 19.6)])
    }

    private static let dropPath = Path { path in
        path.move(to: CGPoint(x: 12, y: 3))
        path.addCurve(to: CGPoint(x: 18, y: 14), control1: CGPoint(x: 16, y: 8), control2: CGPoint(x: 18, y: 11))
        path.addArc(center: CGPoint(x: 12, y: 14), radius: 6, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
        path.addCurve(to: CGPoint(x: 12, y: 3), control1: CGPoint(x: 6, y: 11), control2: CGPoint(x: 8, y: 9))
    }

    private static let fingersPath = Path { path in
        path.addLines([CGPoint(x: 7, y: 20), CGPoint(x: 7, y: 11)])
        path.addLines([CGPoint(x: 12, y: 20), CGPoint(x: 12, y: 5)])
        path.addLines([CGPoint(x: 17, y: 20), CGPoint(x: 17, y: 11)])
    }
}
