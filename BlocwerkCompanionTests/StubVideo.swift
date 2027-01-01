import Foundation
import Synchronization
@testable import Blocwerk

/// An encoder that takes frames, or not, as told, and closes its file as the test says.
final class StubVideo: VideoEncoding {
    private let takesFrames: Mutex<Bool>
    /// Frames the encoder still takes before it fails with `failure`.
    private let framesLeft: Mutex<Int>
    private let failure: (any Error)?
    private let closing: @Sendable () async throws -> Void

    init(
        takesFrames: Bool = true, failure: (any Error)? = nil, after frames: Int = 0,
        closing: @escaping @Sendable () async throws -> Void = {}
    ) {
        self.failure = failure
        framesLeft = Mutex(frames)
        self.takesFrames = Mutex(takesFrames)
        self.closing = closing
    }

    /// A factory for the recorder that hands out a stub by file name and, like the real writer,
    /// leaves a file behind.
    static func factory(
        _ video: @escaping @Sendable (String) -> StubVideo
    ) -> @Sendable (URL, Int, Int) throws -> any VideoEncoding {
        { url, _, _ in
            try Data([0]).write(to: url)
            return video(url.lastPathComponent)
        }
    }

    func take(_ frames: Bool) {
        takesFrames.withLock { $0 = frames }
    }

    func isReady() throws -> Bool {
        if let failure, framesLeft.withLock({ $0 }) <= 0 {
            throw failure
        }
        return takesFrames.withLock { $0 }
    }

    func append(_ image: CameraImage, at seconds: TimeInterval) throws {
        framesLeft.withLock { $0 -= 1 }
    }

    func finish() async throws {
        try await closing()
    }
}
