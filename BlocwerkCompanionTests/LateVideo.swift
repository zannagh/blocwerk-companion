import Foundation
import Synchronization
@testable import Blocwerk

/// The real writer behind an encoder that is busy for its first frames.
final class LateVideo: VideoEncoding {
    private let video: VideoWriter
    private let refusals: Mutex<Int>

    init(_ video: VideoWriter, refusing count: Int) {
        self.video = video
        refusals = Mutex(count)
    }

    func isReady() throws -> Bool {
        let isLate = refusals.withLock { left in
            left -= 1
            return left >= 0
        }
        return try !isLate && video.isReady()
    }

    func append(_ image: CameraImage, at seconds: TimeInterval) throws {
        try video.append(image, at: seconds)
    }

    func finish() async throws {
        try await video.finish()
    }
}
