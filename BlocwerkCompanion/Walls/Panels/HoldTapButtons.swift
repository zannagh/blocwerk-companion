import CoreGraphics

/// What the viewer draws over a wall's photo, for the chip of a tapped hold to keep clear of: the sizes are those of
/// `PanelControls`, `PanelHeatControls` and `PanelEditLink`.
struct HoldTapButtons: Equatable {
    /// The chevrons that show.
    var left = false
    var right = false
    var up = false
    var down = false
    /// The heat is on: its colour scale lies under its three tools.
    var showsHeat = false
    /// The size of the usage colours' legend while they show in place of the cloud; then the # tool is gone.
    var legend: CGSize?
    /// "Last generation · needs update" at the top left.
    var isOutdated = false
    /// The pencil to the hold editor at the top right.
    var offersEdit = false

    static let padding = BWSpace.m
    static let chevron: CGFloat = 44
    static let pencil: CGFloat = 44
    private static let tool: CGFloat = 38
    private static let scale = CGSize(width: 162, height: 32)

    /// How far the pencil stands from the trailing edge: on a photo too flat for both, beside the right chevron.
    static func pencilInset(height: CGFloat, right: Bool) -> CGFloat {
        let isFlat = height / 2 - chevron / 2 < padding + pencil
        return right && isFlat ? chevron + padding : 0
    }

    /// The room the outdated notice leaves for the pencil.
    static func noticeRoom(height: CGFloat, right: Bool, offersEdit: Bool) -> CGFloat {
        offersEdit ? pencil + padding + pencilInset(height: height, right: right) : 0
    }

    /// `notice` is the size of the outdated notice.
    func frames(in visible: CGRect, notice: CGSize) -> [CGRect] {
        let area = visible.insetBy(dx: Self.padding, dy: Self.padding)
        let chevron = Self.chevron, tool = Self.tool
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
            let room = area.width - Self.noticeRoom(height: visible.height, right: right, offersEdit: offersEdit)
            frames.append(CGRect(x: area.minX, y: area.minY, width: min(notice.width, room), height: notice.height))
        }
        if offersEdit {
            let inset = Self.pencilInset(height: visible.height, right: right)
            frames.append(square(area.maxX - inset - Self.pencil, area.minY, Self.pencil))
        }
        if showsHeat {
            let box = legend ?? Self.scale
            let tools: CGFloat = legend == nil ? 3 : 2
            let top = area.maxY - box.height
            frames.append(CGRect(origin: CGPoint(x: area.minX, y: top), size: box))
            frames.append(CGRect(
                x: area.minX, y: top - BWSpace.s - tool, width: tools * tool + (tools - 1) * BWSpace.s, height: tool))
        } else {
            frames.append(square(area.minX, area.maxY - tool, tool))
        }
        return frames
    }
}
