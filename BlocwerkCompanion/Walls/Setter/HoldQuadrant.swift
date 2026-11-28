import Foundation

/// The four choices of the web's radial classify menu and the role each gives a hold.
enum HoldQuadrant: String, CaseIterable, Sendable {
    case top = "Top"
    case start = "Start"
    case middle = "Middle"
    case foot = "Foot"

    var role: HoldRole {
        switch self {
        case .top: HoldRole(kind: .top, usage: .handAndFoot)
        case .start: HoldRole(kind: .start, usage: .handAndFoot)
        case .middle: HoldRole(kind: .normal, usage: .handAndFoot)
        case .foot: HoldRole(kind: .normal, usage: .footOnly)
        }
    }

    /// The choice a role reads as in the menu (a hand-only hold reads as Middle).
    init(_ role: HoldRole) {
        switch role.kind {
        case .top: self = .top
        case .start: self = .start
        case .normal: self = role.usage == .footOnly ? .foot : .middle
        }
    }

    var colour: UInt32 {
        BoulderHoldColors.outline(role)
    }
}
