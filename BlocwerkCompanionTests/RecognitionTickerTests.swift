import CoreGraphics
import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The live view's clock: it runs only while there is something to watch, and nothing of it outlives the page. The
/// clock holds the model, so a model that is released has no clock left.
@MainActor
struct RecognitionTickerTests {
    private nonisolated static let outlining = """
    {"attempt":"6b1b0c2e-1111-4a6f-9c11-00000000aa01","version":2,"stage":"Outlining","holdCount":1,"volumeCount":0,
    "tracedCount":0,"holds":[]}
    """

    private func isReleased(after use: (RecognitionLiveModel) async -> Void) async -> Bool {
        var model: RecognitionLiveModel? = RecognitionLiveModel(clock: { 0 })
        await use(model!)
        weak let gone = model
        model = nil
        for _ in 0..<100 where gone != nil {
            try? await Task.sleep(for: .milliseconds(10))
        }
        return gone == nil
    }

    private func searching() -> RecognitionBatch {
        let stream = RecognitionMadeUpStream(holds: 3)
        return RecognitionBatch(pieces: [.found(3), stream.boxes])
    }

    /// An older instance, or nothing this reader may watch: at the first look or in the middle of a search.
    @Test(arguments: [(404, 0), (403, 0), (404, 1), (403, 1)])
    func nothingKeepsTickingAfterARefusal(status: Int, looksBefore: Int) async throws {
        let first = try DocumentDecoder.decode(RecognitionAnswer.self, from: Data(Self.outlining.utf8))
        let calls = Mutex(0)
        let ask: RecognitionFeed.Ask = { _, _ in
            let call = calls.withLock { count in defer { count += 1 }; return count }
            guard call < looksBefore else {
                throw APIError.status(status)
            }
            return first
        }
        let released = await isReleased { model in
            await model.run(RecognitionFeed.stream(every: .zero, ask))
        }
        #expect(released)
    }

    /// 204 while a search is watched: none runs any more.
    @Test func nothingKeepsTickingWhenTheSearchIsGone() async {
        let released = await isReleased { model in
            let (feed, continuation) = AsyncStream.makeStream(of: RecognitionBatch.self)
            continuation.yield(searching())
            continuation.yield(RecognitionBatch(pieces: [.unavailable]))
            continuation.finish()
            await model.run(feed)
        }
        #expect(released)
    }

    @Test func nothingKeepsTickingAfterThePageIsClosed() async {
        let released = await isReleased { model in
            let (feed, continuation) = AsyncStream.makeStream(of: RecognitionBatch.self)
            continuation.yield(searching())
            let page = Task { await model.run(feed) }
            try? await Task.sleep(for: .milliseconds(100))
            page.cancel()
            await page.value
        }
        #expect(released)
    }
}
