/// What the next segment starts with, once its first frame arrives.
struct SegmentPlan: Equatable, Sendable {
    /// The settings locked for it; the package keeps those of its first segment.
    var cameraLock: CameraLockInfo?
}
