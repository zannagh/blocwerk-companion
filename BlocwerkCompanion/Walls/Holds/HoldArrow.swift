import CoreGraphics

/// One arrow of a hold's pull or squeeze mark in a drawn photo, in points: the shaft from `start` to `tip`, and the
/// head's two barb ends.
struct HoldArrow: Equatable, Sendable {
    let start: CGPoint
    let tip: CGPoint
    let left: CGPoint
    let right: CGPoint
}
