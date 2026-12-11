import Foundation
@testable import Blocwerk

/// Holds a saver busy, as a run that is still writing would, until `end()`: what it is asked meanwhile waits.
struct HealthSaverBusy {
    private let release: AsyncStream<Void>.Continuation
    private let held: Task<Void, any Error>

    init(_ saver: HealthSaver) async {
        let (gate, release) = AsyncStream<Void>.makeStream()
        let (started, didStart) = AsyncStream<Void>.makeStream()
        self.release = release
        held = Task {
            try await saver.alone {
                didStart.yield()
                for await _ in gate {}
            }
        }
        for await _ in started {
            break
        }
    }

    func end() async throws {
        release.finish()
        try await held.value
    }
}
