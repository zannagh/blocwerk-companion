import Foundation

struct RecordingStats: Equatable, Sendable {
    var frameCount = 0
    var depthFrameCount = 0
    var droppedFrameCount = 0
    var duration: TimeInterval = 0
    var byteCount: Int64 = 0
    var segmentCount = 0
}
