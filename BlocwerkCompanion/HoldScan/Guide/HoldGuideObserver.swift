import ARKit

/// After a break (another app, a call) ARKit looks for the old place instead of starting a new world, so the box and
/// the pictures before the break stay valid.
final class HoldGuideObserver: NSObject, ARSessionDelegate {
    private let onFailure: @Sendable (String) -> Void

    init(onFailure: @escaping @Sendable (String) -> Void) {
        self.onFailure = onFailure
    }

    func sessionShouldAttemptRelocalization(_ session: ARSession) -> Bool {
        true
    }

    /// ARKit has stopped for good.
    func session(_ session: ARSession, didFailWithError error: any Error) {
        onFailure(error.localizedDescription)
    }
}
