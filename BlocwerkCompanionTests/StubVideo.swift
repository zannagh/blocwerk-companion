import Foundation
import Synchronization
@testable import Blocwerk

/// An encoder that takes frames, or not, as told, and closes its file as the test says.
final class StubVideo: VideoEncoding {
    private let takesFrames: Mutex<Bool>
    private let closing: @Sendable () async throws -> Void

    init(takesFrames: Bool = true, closing: @escaping @Sendable () async throws -> Void = {}) {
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
        takesFrames.withLock { $0 }
    }

    func append(_ image: CameraImage, at seconds: TimeInterval) throws {}

    func finish() async throws {
        try await closing()
    }
}
