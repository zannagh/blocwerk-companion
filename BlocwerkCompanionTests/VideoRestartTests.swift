import AVFoundation
import Foundation
import Testing
@testable import Blocwerk

/// A video that breaks off while recording does not end the recording: it goes on in a new segment.
struct VideoRestartTests {
    private func manifest(in directory: URL) throws -> CaptureManifest {
        let data = try Data(contentsOf: directory.appending(path: CaptureManifest.fileName))
        return try CaptureManifest.decoder().decode(CaptureManifest.self, from: data)
    }

    @discardableResult
    private func record(_ recorder: CaptureRecorder, at time: Double) async throws -> Bool {
        try await recorder.record(Fixtures.frame(at: time, withDepth: false))
    }

    /// Records a frame as soon as the encoder takes it.
    private func recordTaken(_ recorder: CaptureRecorder, at time: Double) async throws {
        try #require(await waits { (try? await record(recorder, at: time)) == true })
    }

    private static let encoderGone = VideoFailure(
        message: "The operation could not be completed", domain: AVFoundationErrorDomain, code: -11800,
        underlying: "NSOSStatusErrorDomain -12912")

    /// The real writer: a repeated presentation time makes it fail with the same words as the
    /// recordings of 1 January 2027 that ended by themselves.
    @Test func aRealWriterThatFailsIsFollowedByANewSegmentAndBothAreSaved() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let failures = Recorder<VideoFailure>()
        let directory = try await {
            let recorder = CaptureRecorder(
                root: root, manifest: Fixtures.manifest(), videoBroke: { _ = failures.add($0) })
            for time in stride(from: 0.0, through: 7, by: 0.5) {
                try await recordTaken(recorder, at: time)
            }
            try #require(await waits {
                _ = try? await record(recorder, at: 7)
                return !failures.all.isEmpty
            })
            for time in stride(from: 9.0, through: 11, by: 0.5) {
                try await recordTaken(recorder, at: time)
            }
            _ = try await recorder.finish()
            return recorder.directory
        }()

        #expect(failures.all.count == 1)
        #expect(failures.all.first?.domain == AVFoundationErrorDomain)
        #expect(failures.all.first?.code == -11800)
        #expect(failures.all.first?.underlying?.hasPrefix(NSOSStatusErrorDomain) == true)
        let recovered = try manifest(in: directory)
        // At once, not only when the saved scans are opened.
        #expect(recovered.isComplete && recovered.recovery != nil)
        #expect(await PackageRecovery(root: root).recoverAll().isEmpty)
        #expect(recovered.segments.map(\.id) == [0, 1])
        // The first segment keeps what the writer had put on disk, five seconds at a time.
        #expect(recovered.frames.filter { $0.segment == 0 }.count >= 10)
        #expect(recovered.frames.filter { $0.segment == 1 }.map(\.t) == [9, 9.5, 10, 10.5, 11])
    }

    @Test func framesRightAfterTheFailureAreDroppedAndTheLockIsKept() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let lock = CameraLockInfo.unlocked(from: nil)
        let recorder = CaptureRecorder(
            root: root, manifest: Fixtures.manifest(), firstSegment: SegmentPlan(cameraLock: lock),
            makeVideo: StubVideo.factory { name in
                name == "seg0-000.mov" ? StubVideo(failure: RecordingError.videoFailed(Self.encoderGone), after: 1)
                    : StubVideo()
            })

        #expect(try await record(recorder, at: 0))
        #expect(try await record(recorder, at: 0.5) == false)
        #expect(try await record(recorder, at: 1.4) == false)
        #expect(try await record(recorder, at: 1.5))

        let segments = await recorder.manifest.segments
        #expect(segments.map(\.id) == [0, 1])
        #expect(segments.map(\.startTime) == [0, 1.5])
        #expect(await recorder.stats.droppedFrameCount == 2)
    }

    @Test func aVideoThatKeepsFailingStopsTheRecording() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let failures = Recorder<VideoFailure>()
        let recorder = CaptureRecorder(
            root: root, manifest: Fixtures.manifest(),
            makeVideo: { _, _, _ in throw RecordingError.videoFailed(Self.encoderGone) },
            videoBroke: { _ = failures.add($0) })

        for time in 0..<VideoRestarts.most {
            #expect(try await record(recorder, at: Double(time)) == false)
        }
        await #expect(throws: RecordingError.self) {
            try await record(recorder, at: Double(VideoRestarts.most))
        }
        #expect(failures.all.count == VideoRestarts.most)
    }

    @Test func aGoodStretchStartsTheCountAnew() {
        var restarts = VideoRestarts()
        for round in 0..<VideoRestarts.most * 3 {
            let allowed = restarts.allow(at: Double(round) * 60, lasted: 50)
            #expect(allowed)
        }
    }

    @Test func aPauseWhileWaitingKeepsTheRecordingPaused() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let recorder = CaptureRecorder(
            root: root, manifest: Fixtures.manifest(),
            makeVideo: StubVideo.factory { name in
                name == "seg0-000.mov" ? StubVideo(failure: RecordingError.videoFailed(Self.encoderGone), after: 1)
                    : StubVideo()
            })
        try await record(recorder, at: 0)
        #expect(try await record(recorder, at: 0.5) == false)

        try await recorder.pause()
        #expect(try await record(recorder, at: 5) == false)
        await recorder.resume(SegmentPlan())
        #expect(try await record(recorder, at: 6))

        #expect(await recorder.manifest.segments.count == 2)
    }

    @Test func thePipelineNamesDomainCodeAndWhatIsUnderIt() {
        let fields = RecordingError.logFields(of: RecordingError.videoFailed(Self.encoderGone))

        #expect(fields["message"] == "The video could not be written. The operation could not be completed")
        #expect(fields["domain"] == AVFoundationErrorDomain)
        #expect(fields["code"] == "-11800")
        #expect(fields["underlying"] == "NSOSStatusErrorDomain -12912")
    }
}
