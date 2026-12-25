import Foundation

/// What the recorder uses of `VideoWriter`. A protocol, so that a test can stand in an encoder
/// that stops taking frames or cannot close its file.
protocol VideoEncoding: Sendable {
    func isReady() throws -> Bool
    /// Only call after `isReady()` returned true.
    func append(_ image: CameraImage, at seconds: TimeInterval) throws
    func finish() async throws
}
