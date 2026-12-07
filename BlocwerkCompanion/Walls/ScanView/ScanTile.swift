import CoreGraphics

/// A tile to draw: its level, its sha and the rectangle it covers, in pixels of the photo the zoom was made for.
struct ScanTile: Hashable, Sendable {
    let level: Int
    let sha: String
    let rect: CGRect
}
