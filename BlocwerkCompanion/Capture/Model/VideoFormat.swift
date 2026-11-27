/// The video of all segments.
struct VideoFormat: Codable, Equatable, Sendable {
    var codec = "hevc"
    var width: Int
    var height: Int
    var fps: Int
}
