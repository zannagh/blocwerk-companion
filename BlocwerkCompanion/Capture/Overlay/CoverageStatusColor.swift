import SwiftUI
import UIKit

extension CoverageStatus {
    var uiColor: UIColor {
        switch self {
        case .red: UIColor(red: 0.93, green: 0.23, blue: 0.21, alpha: 1)
        case .orange: UIColor(red: 0.98, green: 0.55, blue: 0.13, alpha: 1)
        case .yellow: UIColor(red: 0.98, green: 0.84, blue: 0.16, alpha: 1)
        case .green: UIColor(red: 0.2, green: 0.78, blue: 0.35, alpha: 1)
        }
    }

    var color: Color {
        Color(uiColor: uiColor)
    }

    var label: String {
        switch self {
        case .red: "Not seen"
        case .orange: "Seen once"
        case .yellow: "Needs more angles"
        case .green: "Done"
        }
    }
}

extension OverlayTone {
    var uiColor: UIColor {
        switch self {
        // The detected wall before recording: a calm blue, unlike any coverage colour.
        case .wall: UIColor(red: 0.25, green: 0.55, blue: 0.98, alpha: 1)
        // The far pass: a neutral light grey, the outline being found; not a coverage colour.
        case .outline: UIColor(red: 0.82, green: 0.84, blue: 0.86, alpha: 1)
        case .coverage(let status): status.uiColor
        }
    }
}
