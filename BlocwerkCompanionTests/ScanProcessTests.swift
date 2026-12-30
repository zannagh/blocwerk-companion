import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// "Process this scan" over HTTP against a stub instance: the panel, the start, refusals, older servers and the poll.
@MainActor
struct ScanProcessTests {
    private let wallId = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10")!
    private let scanId = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a11")!

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPWallAdminService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session)
        return (HTTPWallAdminService(client: client), base)
    }

    private var processPath: String {
        "/api/walls/\(WallPaths.id(wallId))/scans/\(WallPaths.id(scanId))/process"
    }

    private func list(_ status: Int) -> Data {
        let scan = #"{"scanId":"\#(WallPaths.id(scanId))","createdAt":"2026-11-28T07:00:00Z","receivedAt":"2026-11-28T07:10:00Z","totalBytes":1,"synthetic":false,"status":\#(status)}"#
        return Data(#"{"mode":"Scan","canSwitchToPanels":true,"scans":[\#(scan)],"mayDeleteScans":false}"#.utf8)
    }

    @Test func thePanelIsReadAndTheChosenPhotosAreSent() async throws {
        let info = #"{"scanId":"\#(WallPaths.id(scanId))","photos":[{"file":"a.jpg","col":0,"row":0},{"file":"b.jpg","col":null,"row":null}],"hasActiveModel":true,"openUpdate":false,"blocked":null,"jobId":null}"#
        let (admin, base) = service { request in
            request.httpMethod == "GET" ? (200, Data(info.utf8)) : (200, Data(#"{"jobId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a12"}"#.utf8))
        }
        let model = ScanProcessModel(wallId: wallId, scanId: scanId)
        await model.load(admin)
        #expect(model.photos.map(\.use) == [true, false] && model.canStart)
        model.photos[0].row = 1
        #expect(await model.start(admin))
        let sent = StubURLProtocol.recorded(for: base)
        #expect(sent[0].url?.path() == "/api/v1/walls/\(WallPaths.id(wallId))/scans/\(WallPaths.id(scanId))/process")
        #expect(sent[1].httpMethod == "POST" && sent[1].url?.path() == processPath)
        let body = try JSONDecoder().decode(ScanProcessRequest.self, from: sent[1].httpBody ?? Data())
        #expect(body == ScanProcessRequest(photos: [ScanPanelPhoto(file: "a.jpg", col: 0, row: 1)]))
        #expect(sent[1].value(forHTTPHeaderField: "Content-Type") == "application/json")
    }

    @Test func aBlockedScanCannotStart() async {
        let info = #"{"scanId":"\#(WallPaths.id(scanId))","photos":[{"file":"a.jpg","col":0,"row":0}],"hasActiveModel":false,"openUpdate":false,"blocked":"The wall has no 3D model yet.","jobId":null}"#
        let (admin, base) = service { _ in (200, Data(info.utf8)) }
        let model = ScanProcessModel(wallId: wallId, scanId: scanId)
        await model.load(admin)
        #expect(!model.canStart && model.info?.blocked == "The wall has no 3D model yet.")
        #expect(await !model.start(admin))
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }

    /// An older instance has the start but not the panel's route: said plainly, and the start sends no body.
    @Test func anOlderServerStartsWithThePackagesOwnPhotos() async throws {
        let (admin, base) = service { request in request.httpMethod == "GET" ? (404, Data()) : (200, Data("{}".utf8)) }
        let model = ScanProcessModel(wallId: wallId, scanId: scanId)
        await model.load(admin)
        #expect(model.isOlderServer && model.failure == nil && model.canStart)
        #expect(await model.start(admin))
        let post = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(post.httpMethod == "POST" && (post.httpBody ?? Data()).isEmpty)
        #expect(post.value(forHTTPHeaderField: "Content-Type") == nil)
    }

    /// The start answers an outsider 403: shown as the server's sentence, never taken for a missing route or a role.
    @Test func refusalsAreShownAsTheServerWordsThem() async {
        let forbidden = #"{"message":"Only the wall's owner and admins may process scans, and not from a wall tablet.","problems":[]}"#
        let (admin, _) = service { _ in (403, Data(forbidden.utf8)) }
        await #expect(throws: WallAdminError.refused("Only the wall's owner and admins may process scans, and not from a wall tablet.")) {
            try await admin.startProcessing(wallId, scanId: scanId, photos: nil)
        }
        let conflict = #"{"message":"Another update of this wall is open.","problems":["Finish or discard it first."]}"#
        let (busy, _) = service { _ in (409, Data(conflict.utf8)) }
        await #expect(throws: WallAdminError.refused("Another update of this wall is open.\n• Finish or discard it first.")) {
            try await busy.startProcessing(wallId, scanId: scanId, photos: nil)
        }
        let (missing, _) = service { _ in (404, Data(#"{"message":"That scan is not a received scan of this wall."}"#.utf8)) }
        let model = ScanProcessModel(wallId: wallId, scanId: scanId)
        await model.load(missing)
        #expect(!model.isOlderServer && model.failure == "That scan is not a received scan of this wall.")
    }

    @Test func afterStartingTheListSaysWhatHappensNext() async {
        let lists = [list(12), list(14)]
        let calls = Mutex(0)
        let (admin, _) = service { _ in (200, lists[min(calls.withLock { value -> Int in value += 1; return value } - 1, 1)]) }
        let model = WallScanListModel(wallId: wallId)
        await model.started(admin, scanId)
        #expect(model.notice == WallScanListModel.queuedMessage && model.hasScanInProgress)
        await model.started(admin, scanId)
        #expect(model.notice == WallScanListModel.importingMessage)
    }

    @Test func thePollStopsOnceNoScanIsInProgress() async {
        let lists = [list(12), list(13), list(15)]
        let calls = Mutex(0)
        let (admin, _) = service { _ in (200, lists[min(calls.withLock { value -> Int in value += 1; return value } - 1, 2)]) }
        let pauses = Mutex(0)
        let model = WallScanListModel(wallId: wallId)
        model.pause = { _ in pauses.withLock { $0 += 1 } }
        await model.load(admin)
        #expect(model.hasScanInProgress)
        await model.follow(admin)
        #expect(!model.hasScanInProgress && model.scans?.scans.first?.status == .imported)
        #expect(pauses.withLock { $0 } == 2 && calls.withLock { $0 } == 3)
    }

    @Test func thePollGivesUpAfterThreeFailedReadsInARow() async {
        let queued = list(12)
        let calls = Mutex(0)
        let (admin, _) = service { _ in
            calls.withLock { value -> Int in value += 1; return value } == 1 ? (200, queued) : (500, Data())
        }
        let pauses = Mutex(0)
        let model = WallScanListModel(wallId: wallId)
        model.pause = { _ in pauses.withLock { $0 += 1 } }
        await model.load(admin)
        await model.follow(admin)
        #expect(pauses.withLock { $0 } == WallScanListModel.pollFailureLimit && calls.withLock { $0 } == 4)
        #expect(model.failure == "The instance could not do this (500)." && model.hasScanInProgress)
    }

    @Test func aFailedReadBetweenGoodOnesDoesNotStopThePoll() async {
        let answers: [(Int, Data)] = [(200, list(12)), (500, Data()), (500, Data()), (200, list(13)), (500, Data()), (200, list(15))]
        let calls = Mutex(0)
        let (admin, _) = service { _ in answers[min(calls.withLock { value -> Int in value += 1; return value } - 1, 5)] }
        let model = WallScanListModel(wallId: wallId)
        model.pause = { _ in }
        await model.load(admin)
        await model.follow(admin)
        #expect(model.scans?.scans.first?.status == .imported && model.failure == nil && calls.withLock { $0 } == 6)
    }

    /// A start whose answer was lost may still have queued the scan: closing the sheet reads the list, and the poll
    /// then has something to follow.
    @Test func closingTheSheetReadsTheListAgain() async {
        let queued = list(12)
        let (admin, base) = service { _ in (200, queued) }
        let model = WallScanListModel(wallId: wallId)
        await model.sheetClosed(admin)
        #expect(model.processing == nil && model.hasScanInProgress && StubURLProtocol.recorded(for: base).count == 1)
    }

    @Test func leavingThePageStopsThePoll() async {
        let queued = list(12)
        let (admin, base) = service { _ in (200, queued) }
        let model = WallScanListModel(wallId: wallId)
        model.pause = { _ in try await Task.sleep(for: .seconds(60)) }
        await model.load(admin)
        let poll = Task { await model.follow(admin) }
        poll.cancel()
        await poll.value
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }

    @Test func theStubQueuesAScan() async throws {
        let stub = StubWallAdminService(source: FixtureWallDataSource())
        let wall = WallFixtureIDs.wide
        let scan = try #require(try await stub.scanSettings(wall).scans.first { $0.processTitle != nil })
        #expect(try await stub.scanProcessInfo(wall, scanId: scan.scanId).photos.count == 2)
        try await stub.startProcessing(wall, scanId: scan.scanId, photos: nil)
        #expect(try await stub.scanSettings(wall).scans.first { $0.scanId == scan.scanId }?.status == .queued)
    }
}
