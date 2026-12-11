import Foundation

/// Where finding the demo wall stands.
enum DemoWallState: Equatable, Sendable {
    /// Not asked yet, or forgotten.
    case idle
    case loading
    /// Found now, or the one last found while the instance cannot be reached.
    case ready(DemoWall)
    /// The instance has no demo wall.
    case missing
    /// It could not be asked and none was found before: the message for the Retry state.
    case failed(String)
}
