import Foundation

/// A hold's link state in the link tool: not linked (blue), linked (green), or linked to more than one hold of the other
/// photo (red, dashed).
enum PanelLinkState: Equatable {
    case unlinked
    case linked
    case double
}
