import Testing
@testable import Blocwerk

struct FramePipelineTests {
    @Test func refusesFramesWhileTheQueueIsFullAndKeepsTheOrder() async throws {
        let recorder = GatedRecorder()
        let pipeline = FramePipeline(recorder: recorder) { _ in }
        #expect(pipeline.offer(try Fixtures.frame(at: 0, withDepth: false)))
        while await !recorder.isHolding {
            await Task.yield()
        }

        let taken = try (1...FramePipeline.queueLength + 2).map {
            pipeline.offer(try Fixtures.frame(at: Double($0), withDepth: false))
        }
        await recorder.open()
        await pipeline.drain()

        let queue = FramePipeline.queueLength
        #expect(taken == Array(repeating: true, count: queue) + [false, false])
        #expect(await recorder.recorded == (0...queue).map(Double.init))
    }

    @Test(arguments: [true, false])
    func reportsWhetherDepthWasWritten(writes: Bool) async throws {
        let recorder = GatedRecorder(writes: writes)
        await recorder.open()
        let handled = DepthResults()
        let pipeline = FramePipeline(
            recorder: recorder,
            depthHandled: { _, written in handled.add(written) },
            report: { _ in })

        _ = pipeline.offer(try Fixtures.frame(at: 1, withDepth: true))
        _ = pipeline.offer(try Fixtures.frame(at: 2, withDepth: false))
        await pipeline.drain()

        #expect(handled.all == [writes])
    }
}
