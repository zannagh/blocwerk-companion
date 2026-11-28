import Foundation

/// How far a multi-panel wall's holds are linked across its panels, as the web's admin hint reads it.
struct WallLinkStatus: Hashable, Sendable {
    let panelCount: Int
    /// Hold pairs linked across panels.
    let linkCount: Int
    /// The admin said the links are done ("Finalize links"); the hint stays hidden until the next update.
    let isFinalized: Bool

    /// The web shows the hint on a wall of two or more panels until the links are finalized.
    var showsHint: Bool {
        panelCount >= 2 && !isFinalized
    }

    var headline: String {
        let links = linkCount == 0
            ? "no holds linked across them"
            : "\(linkCount) hold pair\(linkCount == 1 ? "" : "s") linked across them"
        return "\(panelCount) panels · \(links)"
    }
}
