import CoreGraphics

/// What the viewer draws over a wall's photo, for the chip of a tapped hold to keep clear of: the sizes are those of
/// `PanelControls`, `PanelHeatControls` and `PanelEditLink`.
struct HoldTapButtons: Equatable {
    /// The chevrons that show.
    var left = false
    var right = false
    var up = false
    var down = false
    /// The heat is on: its colour scale lies under its two tools.
    var showsHeat = false
    /// "Last generation · needs update" at the top left.
    var isOutdated = false
    /// The pencil to the hold editor at the top right.
    var offersEdit = false

    static let padding = BWSpace.m
    static let chevron: CGFloat = 44
    static let pencil: CGFloat = 44
    private static let tool: CGFloat = 38
    private static let legend = CGSize(width: 162, height: 32)

    /// `notice` is the size of the outdated notice.
    func frames(in visible: CGRect, notice: CGSize) -> [CGRect] {
        let area = visible.insetBy(dx: Self.padding, dy: Self.padding)
        let chevron = Self.chevron, tool = Self.tool, legend = Self.legend
        func square(_ x: CGFloat, _ y: CGFloat, _ side: CGFloat) -> CGRect {
            CGRect(x: x, y: y, width: side, height: side)
        }
        // "Show all holds" is always there.
        var frames = [square(area.maxX - tool, area.maxY - tool, tool)]
        if left {
            frames.append(square(area.minX, area.midY - chevron / 2, chevron))
        }
        if right {
            frames.append(square(area.maxX - chevron, area.midY - chevron / 2, chevron))
        }
        if up {
            frames.append(square(area.midX - chevron / 2, area.minY, chevron))
        }
        if down {
            frames.append(square(area.midX - chevron / 2, area.maxY - chevron, chevron))
        }
        if isOutdated {
            frames.append(CGRect(x: area.minX, y: area.minY, width: min(notice.width, area.width), height: notice.height))
        }
        if offersEdit {
            frames.append(square(area.maxX - Self.pencil, area.minY, Self.pencil))
        }
        if showsHeat {
            let top = area.maxY - legend.height
            frames.append(CGRect(origin: CGPoint(x: area.minX, y: top), size: legend))
            frames.append(CGRect(
                x: area.minX, y: top - BWSpace.s - tool, width: 2 * tool + BWSpace.s, height: tool))
        } else {
            frames.append(square(area.minX, area.maxY - tool, tool))
        }
        return frames
    }
}
