/// What one frame showed of the wall.
struct FrameObservation: Equatable, Sendable {
    /// Whether the frame counted as a new view.
    var counted: Bool
    /// Patches in the image and in range that the frame saw.
    var seenPatches: Int
    /// Median distance to the wall patches in the image, seen or not; nil when none is.
    var medianDistance: Float?
}
