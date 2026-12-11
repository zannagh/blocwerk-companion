import Foundation

/// The two photos of the link tool.
enum PanelLinkSide {
    case left
    case right

    var other: PanelLinkSide {
        self == .left ? .right : .left
    }
}
