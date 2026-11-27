/// A rendered view: BGRA pixels (optional) and depth along the viewing axis in metres
/// (0 = nothing there).
struct RasterImage: Sendable {
    var width: Int
    var height: Int
    var pixels: [UInt32]
    var depth: [Float]
}
