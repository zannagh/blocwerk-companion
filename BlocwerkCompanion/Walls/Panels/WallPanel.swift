import Foundation

/// One photo the wall view can show: a live panel, or the single photo of a wall without panels.
struct WallPanel: Hashable, Sendable {
    /// The panel, or nil for the single photo (its holds carry no panel).
    let id: UUID?
    let col: Int
    let row: Int
    let sha: String?
    /// The panel lags the wall's generation (a sibling was updated ahead of it).
    let isOutdated: Bool
}
