import Foundation
import Testing
@testable import Blocwerk

/// The set-up progress of a wall: the route's answer, what it adds up to, and the model that reads it.
@MainActor
struct WallProgressTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!

    private func snapshot(_ json: String) throws -> JobProgressSnapshot {
        try DocumentDecoder.decode(JobProgressSnapshot.self, from: Data(json.utf8))
    }

    private let sample = #"""
        {"generatedAt":"2026-12-17T10:00:00Z","recentHours":1,"jobs":[
        {"id":"holdDetection:1","kind":"holdDetection","state":"running","step":3,"totalSteps":8,"percent":37.5,"etaSeconds":null},
        {"id":"holdDetection:2","kind":"holdDetection","state":"queued","step":0,"totalSteps":4},
        {"id":"holdOutline:1","kind":"holdOutline","state":"queued","step":"0","totalSteps":"12"},
        {"id":"gpuScan:1","kind":"gpuScan","state":"running","detail":"Matching photos","percent":40,"etaSeconds":"540"},
        {"id":"capture:1","kind":"capture","state":"succeeded","step":null}]}
        """#

    @Test func batchesAreAddedUpAndTextNumbersAreRead() throws {
        let progress = OnboardingProgress(try snapshot(sample))
        #expect(progress.holdDetection == .init(done: 3, total: 12, isRunning: true))
        #expect(progress.holdDetection?.fraction == 0.25)
        #expect(progress.holdOutline == .init(done: 0, total: 12, isRunning: false))
        #expect(progress.scan?.etaSeconds == 540 && progress.scan?.detail == "Matching photos")
    }

    @Test func onlyTheCurrentRunsBatchesAreAddedUpAndOddNumbersDoNotCrash() throws {
        let mixed = #"""
            {"jobs":[{"id":"a","kind":"holdDetection","state":"succeeded","step":8,"totalSteps":8},
            {"id":"b","kind":"holdDetection","state":"running","step":"NaN","totalSteps":1e20},
            {"id":"c","kind":"holdDetection","state":"queued","step":0,"totalSteps":4}]}
            """#
        #expect(OnboardingProgress(try snapshot(mixed)).holdDetection == .init(done: 0, total: 4, isRunning: true))
    }

    @Test func aBrokenRunnerNoticeDoesNotFailThePanel() throws {
        let json = #"{"scanId":"\#(UUID().uuidString)","photos":[],"hasActiveModel":false,"openUpdate":false,"blocked":null,"jobId":null,"runner":{"state":null,"lastSeenAt":"yesterday"}}"#
        #expect(try DocumentDecoder.decode(ScanProcessInfo.self, from: Data(json.utf8)).runner?.text == nil)
    }

    @Test func endedJobsAreNoNewsAndUnknownFieldsDoNotBreakTheRead() throws {
        let ended = #"""
            {"jobs":[{"id":"a","kind":"holdOutline","state":"succeeded","step":5,"totalSteps":5,"future":{"x":1}},
            {"id":"b","kind":"gpuScan","state":"failed","percent":"soon"}]}
            """#
        #expect(OnboardingProgress(try snapshot(ended)).isEmpty)
    }

    @Test func theTimeLeftIsRoundedAndUnknownStaysUnsaid() {
        #expect(OnboardingProgress.remaining(nil) == nil)
        #expect(OnboardingProgress.remaining(30) == "less than a minute left")
        #expect(OnboardingProgress.remaining(540) == "about 9 min left")
        #expect(OnboardingProgress.remaining(3600) == "about 1 h left")
        #expect(OnboardingProgress.remaining(5400) == "about 1 h 30 min left")
    }

    @Test func theModelAsksTheWallsRouteAndKeepsWhatItHadWhenAReadFails() async throws {
        let (session, base) = StubURLProtocol.session { [sample] _ in (200, Data(sample.utf8)) }
        let model = WallProgressModel(wallId: wall, client: APIClient(baseURL: base, session: session))
        await model.refresh()
        #expect(model.progress?.scan != nil)
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/progress")
        let (refusing, refusedBase) = StubURLProtocol.session { _ in (403, Data(#"{"message":"admins only"}"#.utf8)) }
        let refused = WallProgressModel(wallId: wall, client: APIClient(baseURL: refusedBase, session: refusing))
        await refused.refresh()
        #expect(refused.progress == nil)
    }

    @Test func aRefusalStopsTheFollowingForGood() async throws {
        let (session, base) = StubURLProtocol.session { _ in (403, Data(#"{"message":"admins only"}"#.utf8)) }
        let model = WallProgressModel(wallId: wall, client: APIClient(baseURL: base, session: session))
        await model.follow()
        #expect(model.isRefused && model.progress == nil)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }

    @Test func anEmptyAnswerShowsNothing() async throws {
        let (session, base) = StubURLProtocol.session { _ in (200, Data(#"{"jobs":[]}"#.utf8)) }
        let model = WallProgressModel(wallId: wall, client: APIClient(baseURL: base, session: session))
        await model.refresh()
        #expect(model.progress == nil)
    }

    @Test func theRunnerNoticeTellsOnlyWhenNoScanComputerIsFree() throws {
        func info(_ runner: String) throws -> ScanProcessInfo {
            let json = #"{"scanId":"\#(UUID().uuidString)","photos":[],"hasActiveModel":false,"openUpdate":false,"blocked":null,"jobId":null,"runner":\#(runner)}"#
            return try DocumentDecoder.decode(ScanProcessInfo.self, from: Data(json.utf8))
        }
        #expect(try info(#"{"state":"Online","reason":null,"message":null,"lastSeenAt":"2026-12-17T10:00:00Z"}"#).runner?.text == nil)
        let none = try #require(try info(#"{"state":"None","reason":"NoCreateRunner","message":"No scan computer can make a wall's first 3D model yet.","lastSeenAt":null}"#).runner)
        #expect(none.text == "No scan computer can make a wall's first 3D model yet." && none.isWarning)
        let busy = try #require(try info(#"{"state":"Busy","reason":null,"message":"Busy.","lastSeenAt":null}"#).runner)
        #expect(busy.text == "Busy." && !busy.isWarning)
        let older = #"{"scanId":"\#(UUID().uuidString)","photos":[],"hasActiveModel":false,"openUpdate":false,"blocked":null,"jobId":null}"#
        #expect(try DocumentDecoder.decode(ScanProcessInfo.self, from: Data(older.utf8)).runner == nil)
    }

    @Test func theScanFirstStepKeepsTheRunnerNoticeUntilScanningAgain() async {
        let notice = ScanRunnerNotice(state: "None", reason: "NoCreateRunner", message: "No first model yet.", lastSeenAt: nil)
        let scanId = UUID()
        let owner = ScanFirstOwner(instance: URL(string: "https://blocwerk.invalid")!, account: UUID())
        let model = WallScanFirstModel(pending: ScanFirstPending(wallId: wall, wallName: "Attic", owner: owner), memory: .isolated())
        let started = Date(timeIntervalSince1970: 1_800_000_000)
        model.recordingOpened(at: started)
        model.recordingClosed([CapturePackage(
            url: URL(filePath: "/tmp/Scans/new"), byteCount: 1, scanId: scanId, startedAt: started.addingTimeInterval(5),
            frameCount: 1, isComplete: true)])
        let info = ScanProcessInfo(
            scanId: scanId, photos: [], hasActiveModel: false, openUpdate: false, blocked: nil, jobId: nil, runner: notice)
        await model.checkProcessing { _, _ in info }
        #expect(model.outcome == .ready(scanId) && model.runnerNotice == notice)
        model.scanAgain()
        #expect(model.runnerNotice == nil)
    }
}
