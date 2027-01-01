import Foundation
import Testing
@testable import Blocwerk

/// The recording stops when its video cannot be saved.
struct CaptureStallTests {
    private static let stalled = "The iPhone has not saved any video for 5 seconds."

    private func manifest(in directory: URL) throws -> CaptureManifest {
        let data = try Data(contentsOf: directory.appending(path: CaptureManifest.fileName))
        return try CaptureManifest.decoder().decode(CaptureManifest.self, from: data)
    }

    private func makeRecorder(in root: URL, _ video: StubVideo) -> CaptureRecorder {
        CaptureRecorder(root: root, manifest: Fixtures.manifest(), makeVideo: StubVideo.factory { _ in video })
    }

    @discardableResult
    private func record(_ recorder: CaptureRecorder, at time: Double) async throws -> Bool {
        try await recorder.record(Fixtures.frame(at: time, withDepth: false))
    }

    /// Frames half a second apart, none of which the encoder may take.
    private func refuse(_ recorder: CaptureRecorder, from start: Double, through end: Double) async throws {
        for time in stride(from: start, through: end, by: 0.5) {
            #expect(try await record(recorder, at: time) == false)
        }
    }

    private func expectStall(_ recorder: CaptureRecorder, at time: Double) async throws {
        let frame = try Fixtures.frame(at: time, withDepth: false)
        let error = await #expect(throws: RecordingError.self) {
            try await recorder.record(frame)
        }
        #expect(error?.localizedDescription == Self.stalled)
    }

    @Test func aPieceThatCannotBeClosedStopsTheRecording() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let failing = StubVideo { throw RecordingError.videoFailed(VideoFailure(message: "The disk is full.")) }
        let recorder = CaptureRecorder(
            root: root, manifest: Fixtures.manifest(), pieceDuration: 1,
            makeVideo: StubVideo.factory { $0 == "seg0-000.mov" ? failing : StubVideo() })
        try await record(recorder, at: 0)
        try await record(recorder, at: 1)

        var taken = 2
        let later = try Fixtures.frame(at: 1.5, withDepth: false)
        try #require(await waits {
            do {
                try await recorder.record(later)
                taken += 1
                return false
            } catch {
                return true
            }
        })
        await #expect(throws: RecordingError.self) {
            try await recorder.record(later)
        }
        await #expect(throws: RecordingError.self) {
            try await recorder.finish()
        }

        let manifest = try manifest(in: recorder.directory)
        #expect(!manifest.isComplete)
        #expect(manifest.frames.count == taken)
        for piece in manifest.segments.flatMap(\.videos) {
            #expect(FileManager.default.fileExists(atPath: recorder.directory.appending(path: piece.file).path))
        }
    }

    @Test func aPauseWaitsForEveryPieceBeforeItThrows() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let gate = AsyncGate()
        let secondClosed = Recorder<Bool>()
        let first = StubVideo { throw RecordingError.videoFailed(VideoFailure(message: "first")) }
        let second = StubVideo {
            await gate.wait()
            _ = secondClosed.add(true)
            throw RecordingError.videoFailed(VideoFailure(message: "second"))
        }
        let recorder = CaptureRecorder(
            root: root, manifest: Fixtures.manifest(), pieceDuration: 1,
            makeVideo: StubVideo.factory { name in
                name == "seg0-000.mov" ? first : name == "seg0-001.mov" ? second : StubVideo()
            })
        try await record(recorder, at: 0)
        try await record(recorder, at: 1)
        // The first piece fails on its own time; the frame that starts the third piece may already meet it.
        _ = try? await record(recorder, at: 2)

        let pausing = Task {
            do {
                try await recorder.pause()
                return "no error"
            } catch {
                return "\(error.localizedDescription) after \(secondClosed.all.count) closed"
            }
        }
        await gate.requested()
        // Room for a pause that does not wait to come back.
        for _ in 0..<200 {
            _ = await recorder.stats
            await Task.yield()
        }
        gate.release()

        let firstError = RecordingError.videoFailed(VideoFailure(message: "first")).localizedDescription
        #expect(await pausing.value == "\(firstError) after 1 closed")
    }

    @Test func aFinishBesideAWaitingPauseKnowsOfAFailedPiece() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let gate = AsyncGate()
        let failing = StubVideo { throw RecordingError.videoFailed(VideoFailure(message: "first")) }
        let held = StubVideo { await gate.wait() }
        let recorder = CaptureRecorder(
            root: root, manifest: Fixtures.manifest(), pieceDuration: 1,
            makeVideo: StubVideo.factory { $0 == "seg0-000.mov" ? failing : held })
        try await record(recorder, at: 0)
        try await record(recorder, at: 1)
        let pausing = Task { try? await recorder.pause() }
        await gate.requested()
        try #require(await waits { await recorder.closingError != nil })

        let finishing = Task { try? await recorder.finish() }
        gate.release()
        _ = await finishing.value
        await pausing.value

        #expect(try manifest(in: recorder.directory).isComplete == false)
    }

    /// The pause already waits for the piece, and it has not failed yet when Finish is tapped.
    @Test func aFinishBesideAWaitingPauseWaitsForTheSamePiece() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let gate = AsyncGate()
        let video = StubVideo {
            await gate.wait()
            throw RecordingError.videoFailed(VideoFailure(message: "The disk is full."))
        }
        let recorder = makeRecorder(in: root, video)
        try await record(recorder, at: 0)
        let pausing = Task { try? await recorder.pause() }
        await gate.requested()
        let finished = Recorder<Bool>()
        let finishing = Task {
            defer { _ = finished.add(true) }
            _ = try await recorder.finish()
        }
        try #require(await waits { await recorder.isClosed })
        // Room for a finish that does not wait to come back.
        for _ in 0..<200 {
            _ = await recorder.stats
            await Task.yield()
        }

        #expect(finished.all.isEmpty)
        gate.release()
        await #expect(throws: RecordingError.self) {
            try await finishing.value
        }
        await pausing.value
        #expect(try manifest(in: recorder.directory).isComplete == false)
        #expect(await recorder.closingPieces.isEmpty)
    }

    @Test func aFinishBesideAWaitingPauseLeavesACompletePackage() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let gate = AsyncGate()
        let recorder = makeRecorder(in: root, StubVideo { await gate.wait() })
        try await record(recorder, at: 0)
        let pausing = Task { try await recorder.pause() }
        await gate.requested()
        let finishing = Task { try await recorder.finish() }
        try #require(await waits { await recorder.isClosed })

        gate.release()
        _ = try await finishing.value
        try await pausing.value

        #expect(try manifest(in: recorder.directory).isComplete)
        let journal = recorder.directory.appending(path: FrameJournal.fileName)
        #expect(!FileManager.default.fileExists(atPath: journal.path))
    }

    /// The pause encodes its copy off the actor; when it is ready, the finish may have written the last one.
    @Test func aPausesManifestDoesNotReplaceTheFinishedOne() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = makeRecorder(in: root, StubVideo())
        try await record(recorder, at: 0)
        _ = try await recorder.finish()
        let last = recorder.directory.appending(path: CaptureManifest.fileName)
        try Data("last".utf8).write(to: last)

        try await recorder.saveManifestUnlessClosed()

        #expect(try Data(contentsOf: last) == Data("last".utf8))
    }

    @Test func anEncoderThatNeverClosesDoesNotHoldTheFinish() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let gate = AsyncGate()
        defer { gate.release() }
        let recorder = CaptureRecorder(
            root: root, manifest: Fixtures.manifest(), closingLimit: 0,
            makeVideo: StubVideo.factory { _ in StubVideo { await gate.wait() } })
        try await record(recorder, at: 0)

        let error = await #expect(throws: RecordingError.self) {
            try await recorder.finish()
        }

        #expect(error?.localizedDescription == "The iPhone did not finish saving the video within 30 seconds.")
        let manifest = try manifest(in: recorder.directory)
        #expect(!manifest.isComplete && manifest.frames.count == 1)
    }

    @Test func refusedFramesStopTheRecordingAfterFiveSeconds() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = makeRecorder(in: root, StubVideo(takesFrames: false))
        try await refuse(recorder, from: 1, through: 5.5)
        #expect(try await record(recorder, at: 5.99) == false)

        try await expectStall(recorder, at: 6)

        #expect(await recorder.stats.droppedFrameCount == 12)
        #expect(await recorder.stats.frameCount == 0)
        _ = try await recorder.finish()
        #expect(try manifest(in: recorder.directory).isComplete == false)
    }

    @Test func aPauseStartsTheCountAnew() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = makeRecorder(in: root, StubVideo(takesFrames: false))
        try await refuse(recorder, from: 1, through: 5)
        try await recorder.pause()
        await recorder.resume(SegmentPlan())

        // No gap in the timestamps: only the pause is between the two runs.
        try await refuse(recorder, from: 5.5, through: 10)

        try await expectStall(recorder, at: 10.5)
    }

    @Test func aTakenFrameStartsTheCountAnew() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let video = StubVideo(takesFrames: false)
        let recorder = makeRecorder(in: root, video)
        try await refuse(recorder, from: 1, through: 5)
        video.take(true)
        #expect(try await record(recorder, at: 5.5))
        video.take(false)

        try await refuse(recorder, from: 6, through: 10.5)

        try await expectStall(recorder, at: 11)
    }

    @Test func timeWithoutOfferedFramesDoesNotCount() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = makeRecorder(in: root, StubVideo(takesFrames: false))
        try await refuse(recorder, from: 1, through: 3)

        try await refuse(recorder, from: 20, through: 24.5)

        try await expectStall(recorder, at: 25)
    }

    @Test func thePipelineReportsAStallOnce() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let failures = Recorder<String>()
        let pipeline = FramePipeline(recorder: makeRecorder(in: root, StubVideo(takesFrames: false))) { event in
            if case .recordingFailed(let error) = event {
                _ = failures.add(error.localizedDescription)
            }
        }
        for time in stride(from: 0.0, through: 5, by: 0.5) {
            let frame = try Fixtures.frame(at: time, withDepth: false)
            try #require(await waits { pipeline.offer(frame) })
        }
        try #require(await waits { !failures.all.isEmpty })

        _ = pipeline.offer(try Fixtures.frame(at: 5.5, withDepth: false))
        await pipeline.drain()

        #expect(failures.all == [Self.stalled])
    }
}
