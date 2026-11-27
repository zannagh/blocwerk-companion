import Foundation

struct VideoInfo: Codable, Equatable, Sendable {
    var file: String
    var codec: String
    var width: Int
    var height: Int
    /// ARFrame timestamp of the video's first frame: frame time = timeOffset + video time.
    var timeOffset: TimeInterval
}
