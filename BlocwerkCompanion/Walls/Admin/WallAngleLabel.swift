import Foundation

/// The web's words for a wall angle (`WallAngleRange.Label`).
enum WallAngleLabel {
    static let range = 0...90

    static func text(_ angle: Int) -> String {
        switch angle {
        case ...0: "vertical"
        case ..<15: "slab-ish"
        case ..<35: "gentle overhang"
        case ..<60: "overhang"
        case ..<80: "steep overhang"
        default: "roof"
        }
    }
}
