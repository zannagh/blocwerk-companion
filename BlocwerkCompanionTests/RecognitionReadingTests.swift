import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// Reading a running recognition over pauses and failures.
struct RecognitionReadingTests {
    private func answer(_ stage: String, _ version: Int) throws -> RecognitionAnswer {
        let text = """
        {"attempt":"6b1b0c2e-1111-4a6f-9c11-00000000aa01","version":\(version),"stage":"\(stage)","holdCount":1,
        "volumeCount":0,"tracedCount":0,"holds":[]}
        """
        return try DocumentDecoder.decode(RecognitionAnswer.self, from: Data(text.utf8))
    }

    /// The app was in the background: the next look asks from the version reached, and an ended search is not read
    /// again.
    @Test func aReadingAfterAPauseGoesOnWhereItStopped() async throws {
        let answers = [try answer("Outlining", 2), try answer("Done", 3)]
        let asked = Mutex<[Int?]>([])
        let ask: RecognitionFeed.Ask = { _, since in
            let call = asked.withLock { all in
                all.append(since)
                return all.count
            }
            return answers[min(call, 2) - 1]
        }
        let memory = RecognitionMemory()
        for await _ in RecognitionFeed.stream(every: .seconds(60), memory: memory, ask) {
            break
        }
        for await _ in RecognitionFeed.stream(every: .zero, memory: memory, ask) {}
        for await _ in RecognitionFeed.stream(every: .zero, memory: memory, ask) {}
        #expect(asked.withLock { $0 } == [nil, 2])
    }

    @Test func failuresAreAskedAboutLessAndLessOften() async {
        let failing: RecognitionFeed.Ask = { _, _ in throw URLError(.notConnectedToInternet) }
        var reader = RecognitionReader()
        var waits: [Duration?] = []
        for _ in 0..<6 {
            waits.append(await reader.read(failing).wait)
        }
        #expect(waits == [1, 2, 4, 8, 10, 10].map { Duration.seconds($0) })
        // An answer, here "nothing runs", starts over.
        _ = await reader.read { _, _ in nil }
        let again = await reader.read(failing).wait
        #expect(again == .seconds(1))
    }
}
