/// What the next segment will be, once its first frame arrives.
struct SegmentPlan: Equatable, Sendable {
    var worldFrame: Int
    var cameraLock: CameraLockInfo?
}
