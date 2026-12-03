import Foundation

/// A place a photo can be for: one of the wall's panels with its old photo, or an empty place next to them.
struct PanelPlace: Hashable, Sendable, Identifiable {
    let cell: PanelCell
    /// The panel's current photo; nil for an empty place, and for a panel without a photo.
    let sha: String?
    /// The wall has a panel here.
    let isLive: Bool

    var id: PanelCell { cell }
}
