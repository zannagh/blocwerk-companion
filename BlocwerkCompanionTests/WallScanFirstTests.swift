import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// "Scan it" on Create Wall: the wall is made without its photo, the scan recorded for it is picked, its upload is
/// followed, and the instance is asked once whether it can process it; a refusal is kept in its words, never retried.
@MainActor
struct WallScanFirstTests {
    private let wallId = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10")!
    private let scanId = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a11")!
    private let opened = Date(timeIntervalSince1970: 1_800_000_000)
    private let pending = ScanFirstPending(
        wallId: UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10")!, wallName: "Garage",
        owner: ScanFirstOwner(instance: URL(string: "https://blocwerk.invalid")!, account: UUID()))
    private let memory = ScanFirstMemory.isolated()
    private static let refusal = "The wall has no 3D model yet; scans can only update walls that have one."

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPWallAdminService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session)
        return (HTTPWallAdminService(client: client), base)
    }

    private func info(blocked: String?) -> Data {
        let reason = blocked.map { #""\#($0)""# } ?? "null"
        return Data(#"{"scanId":"\#(WallPaths.id(scanId))","photos":[{"file":"a.jpg","col":0,"row":0}],"hasActiveModel":false,"openUpdate":false,"blocked":\#(reason),"jobId":null}"#.utf8)
    }

    private func package(_ name: String, id: UUID?, at offset: TimeInterval, complete: Bool = true) -> CapturePackage {
        CapturePackage(
            url: URL(filePath: "/tmp/Scans/\(name)"), byteCount: 1, scanId: id, startedAt: opened.addingTimeInterval(offset),
            frameCount: 1, isComplete: complete)
    }

    private func record(_ status: ScanUploadStatus, wall: UUID? = nil) -> ScanUploadRecord {
        ScanUploadRecord(
            scanId: scanId, folderName: "new", wallId: wall ?? wallId, wallName: "Garage", instance: "i", instanceHost: "h",
            allowsCellular: false, startedAt: opened, status: status)
    }

    /// A model whose recorder closed with `new` (the scan of this wall) beside older and unfinished ones.
    private func recorded() -> WallScanFirstModel {
        let model = WallScanFirstModel(pending: pending, memory: memory)
        model.recordingOpened(at: opened)
        model.recordingClosed([
            package("old", id: UUID(), at: -60), package("broken", id: UUID(), at: 30, complete: false),
            package("new", id: scanId, at: 10),
        ])
        return model
    }

    @Test func theNewestFinishedScanSinceTheRecorderOpenedIsTheWalls() {
        let model = recorded()
        #expect(model.package?.scanId == scanId && model.notice == nil)
        #expect(model.step(record: nil) == .upload(package("new", id: scanId, at: 10)))
    }

    @Test func closingTheRecorderWithoutAScanSaysSoAndStaysOnScan() {
        let model = WallScanFirstModel(pending: pending, memory: memory)
        model.recordingOpened(at: opened)
        model.recordingClosed([package("old", id: UUID(), at: -60)])
        #expect(model.step(record: nil) == .scan && model.notice == WallScanFirstModel.noScanMessage)
        // A close without an open (the sheet dismissed twice) changes nothing.
        model.recordingClosed([package("new", id: scanId, at: 10)])
        #expect(model.package == nil)
    }

    @Test func theUploadIsFollowedUntilItArrives() {
        let model = recorded()
        #expect(model.step(record: record(.uploading)) == .uploading(package("new", id: scanId, at: 10)))
        #expect(model.step(record: record(.stopped(message: "Paused."))) == .uploading(package("new", id: scanId, at: 10)))
        #expect(model.step(record: record(.uploading, wall: UUID())) == .upload(package("new", id: scanId, at: 10)))
        #expect(model.step(record: record(.received(at: opened))) == .checking)
    }

    @Test func aRefusalIsShownInTheInstancesWordsAndNotAskedAgain() async {
        let refusal = info(blocked: Self.refusal)
        let (admin, base) = service { _ in (200, refusal) }
        let model = recorded()
        await model.checkProcessing(admin)
        #expect(model.step(record: record(.received(at: opened))) == .refused(Self.refusal))
        await model.checkProcessing(admin)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
        #expect(StubURLProtocol.recorded(for: base)[0].url?.path()
            == "/api/v1/walls/\(WallPaths.id(wallId))/scans/\(WallPaths.id(scanId))/process")
    }

    @Test func anOpenWayLeadsToProcessing() async {
        let ready = info(blocked: nil)
        let (admin, _) = service { _ in (200, ready) }
        let model = recorded()
        await model.checkProcessing(admin)
        #expect(model.outcome == .ready(scanId))
        model.processingStarted()
        #expect(model.step(record: record(.received(at: opened))) == .started)
    }

    /// An instance without the panel's route still processes: the process sheet starts with the scan's own photos.
    @Test func anOlderInstanceIsReady() async {
        let (admin, _) = service { _ in (404, Data()) }
        let model = recorded()
        await model.checkProcessing(admin)
        #expect(model.outcome == .ready(scanId))
    }

    @Test func aFailedQuestionIsAskedAgainOnlyOnATap() async {
        let calls = Mutex(0)
        let ready = info(blocked: nil)
        let (admin, _) = service { _ in
            calls.withLock { $0 += 1; return $0 } == 1 ? (500, Data()) : (200, ready)
        }
        let model = recorded()
        await model.checkProcessing(admin)
        guard case .failed = model.outcome else {
            Issue.record("no failure: \(String(describing: model.outcome))")
            return
        }
        await model.checkProcessing(admin)
        #expect(model.outcome == .ready(scanId) && calls.withLock { $0 } == 2)
    }

    @Test func withoutAServiceItFailsInsteadOfWaiting() async {
        let model = recorded()
        await model.checkProcessing(nil)
        #expect(model.outcome == .failed(WallAdminError.notAvailable.errorDescription ?? ""))
    }

    @Test func aDeletedScanGoesBackToScanningAndARenewedOneIsReadAgain() {
        let model = recorded()
        let renewed = UUID()
        model.packageChanged([package("new", id: renewed, at: 10)])
        #expect(model.package?.scanId == renewed && model.outcome == nil)
        model.packageChanged([])
        #expect(model.step(record: nil) == .scan)
    }

    @Test func aScanFirstWallIsCreatedWithoutItsPhotoAndAPhotoWallWithIt() async {
        let created = Data(#"{"wallId":"\#(wallId.uuidString.lowercased())","name":"Garage","description":null,"angle":30}"#.utf8)
        for start in [WallCreateStart.scan, .photo] {
            let (admin, base) = service { request in
                request.httpMethod == "POST" ? (200, created) : (200, Data(#"{"photoSha":"abc"}"#.utf8))
            }
            let model = WallCreateModel(memory: .isolated())
            model.owner = pending.owner
            model.form = WallCreateForm(name: "Garage", angle: 30)
            model.setPhoto(WallCreatePhoto(jpeg: Data([1]), preview: nil))
            #expect(model.start == .photo, "photo first, as before")
            model.start = start
            await model.submit(admin)
            #expect(model.phase == .created(wallId, photoProblem: nil) && model.created?.name == "Garage")
            #expect(StubURLProtocol.recorded(for: base).map(\.httpMethod) == (start == .scan ? ["POST"] : ["POST", "PUT"]))
        }
    }
}
