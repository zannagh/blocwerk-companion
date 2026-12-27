import CoreGraphics
import Foundation

/// Everything the canvas draws of one floor.
struct GymMapPicture: Equatable, Sendable {
    let floorId: UUID
    let outline: [CGPoint]?
    let walls: [GymMapWall]
    let labels: [GymMapLabel]
    let patches: [GymMapPatch]
    let dots: [GymMapDot]
    var open: UUID?
    var isFiltered = false
    var mats: [GymMapZone] = []
    var climbing: [GymMapZone] = []
    var stairs: [GymMapStairs] = []
    /// Every dot large and with its grade, whatever the zoom.
    var hasLargeDots = false
    /// A section's name stays inside the part of it that shows.
    var cutsNames = false
    /// Points per floor unit at which the whole floor fits the free part of the screen: the pills fade relative to it.
    var wholeScale: CGFloat = 0
}
