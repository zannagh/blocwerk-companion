import Foundation

/// A boulder's hold colours, as the server's `BoulderHoldColors`: start green, top purple, hands blue, feet orange.
enum BoulderHoldColors {
    static let start: UInt32 = 0x4CAF50
    static let top: UInt32 = 0x9C27B0
    static let normal: UInt32 = 0x2196F3
    static let foot: UInt32 = 0xFF9800

    static func stroke(_ kind: HoldRole.Kind) -> UInt32 {
        switch kind {
        case .start: start
        case .top: top
        case .normal: normal
        }
    }

    /// The outline: a start or top in its own colour, else orange for a foot-only hold.
    static func outline(_ role: HoldRole) -> UInt32 {
        switch role.kind {
        case .start, .top: stroke(role.kind)
        case .normal: role.usage == .footOnly ? foot : normal
        }
    }
}
