import Foundation
import Synchronization
import Testing
@testable import Blocwerk

struct RecoveryFlightsTests {
    private final class PassCount: Sendable {
        private let count = Mutex(0)

        var value: Int {
            count.withLock { $0 }
        }

        func add() {
            count.withLock { $0 += 1 }
        }
    }

    @Test func aCallerDuringAPassGetsItsResult() async throws {
        let flights = RecoveryFlights()
        let gate = AsyncGate()
        let passes = PassCount()
        let root = Fixtures.temporaryDirectory()
        let recovered = [root.appending(path: "scan")]
        let pass: @Sendable () async -> [URL] = {
            passes.add()
            await gate.wait()
            return recovered
        }

        let first = Task { await flights.run(root, pass: pass) }
        await gate.requested()
        let second = Task { await flights.run(root, pass: pass) }
        // Time for the second caller to reach the actor while the first pass is held.
        try await Task.sleep(for: .milliseconds(100))
        gate.release()

        let results = await [first.value, second.value]
        #expect(results == [recovered, recovered])
        #expect(passes.value == 1)
        // The next caller after it runs its own pass.
        _ = await flights.run(root, pass: pass)
        #expect(passes.value == 2)
    }
}
