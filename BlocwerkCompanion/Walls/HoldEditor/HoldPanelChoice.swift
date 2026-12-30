import Foundation

/// Which photo the wall editor opens after the wall was read.
enum HoldPanelChoice {
    /// The one to open; nil to leave what is open. `shown` is the open photo's, nil before the first; one that is gone
    /// from the wall gives way to the first. `reopens` opens the shown one anew.
    static func toOpen(in panels: [WallPanel], shown: UUID?, start: UUID?, reopens: Bool) -> WallPanel? {
        guard let shown else {
            return panels.first { $0.id == start } ?? panels.first
        }
        guard let panel = panels.first(where: { $0.id == shown }) else {
            return panels.first
        }
        return reopens ? panel : nil
    }
}
