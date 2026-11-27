import Foundation

/// One depth map with its confidence map, at a lower rate than the frames.
struct DepthEntry: Codable, Equatable, Sendable {
    /// Session time of the frame it belongs to.
    var t: TimeInterval
    var segment: Int
    var file: String
    var confidenceFile: String?
    var width: Int
    var height: Int
}
