import Foundation

extension BoulderOriginal {
    /// The old photo to show beside the picker's panel: the one of the same grid cell when it carries the boulder's
    /// holds, else the photo carrying most of them.
    func panel(beside shown: WallPanel?) -> WallPanel? {
        let same = shown.flatMap { shown in
            grid.panels.first { $0.col == shown.col && $0.row == shown.row && $0.id.map(panels.contains) == true }
        }
        return same ?? start
    }
}
