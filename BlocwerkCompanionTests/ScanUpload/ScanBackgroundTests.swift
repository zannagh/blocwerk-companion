import Foundation
import Testing
@testable import Blocwerk

/// The pieces of the background sender that run without the system: task names, waiters, answers, the network rule.
struct ScanBackgroundTests {
    @Test func aTaskNameCarriesItsInstanceWallScanAndFile() throws {
        let key = ScanTaskKey(origin: "https://x.test:8443", wallId: UUID(), scanId: UUID(), name: "video/seg0-000.mov")

        #expect(ScanTaskKey(key.text) == key)
        #expect(ScanTaskKey("https://x.test not-a-wall \(UUID().uuidString) video/x.mov") == nil)
        #expect(ScanTaskKey(nil) == nil)
    }

    @Test func aFileRequestNamesItsTask() {
        let wallId = UUID()
        let scanId = UUID()
        let url = URL(string: "https://X.test/api/walls/\(wallId.uuidString.lowercased())/scans/\(scanId.uuidString.lowercased())/files/video/a.mov")!

        #expect(ScanTaskKey(request: url, name: "video/a.mov") == ScanTaskKey(origin: "https://x.test", wallId: wallId, scanId: scanId, name: "video/a.mov"))
        #expect(ScanTaskKey(request: URL(string: "https://x.test/api/walls")!, name: "x") == nil)
    }

    @Test func aWakeHandlerIsCalledOnceAndASecondWakeCallsTheFirst() async {
        let calls = Recorder<String>()
        let id = "test.\(UUID().uuidString)"

        BackgroundCompletions.store(SystemCompletion { _ = calls.add("first") }, for: id)
        BackgroundCompletions.store(SystemCompletion { _ = calls.add("second") }, for: id)
        let finished = BackgroundCompletions.finish(id)
        let again = BackgroundCompletions.finish(id)

        #expect(finished && !again)
        #expect(await eventually { calls.all.count == 2 })
        #expect(calls.all == ["first", "second"])
    }

    @Test func anAnswerFromAnotherOriginIsNoAnswer() throws {
        let request = URL(string: "https://x.test/api/walls/w/scans/s/files/mesh/arkit.ply")!
        let elsewhere = HTTPURLResponse(url: URL(string: "https://evil.test/x")!, statusCode: 200, httpVersion: nil, headerFields: nil)
        let here = HTTPURLResponse(url: request, statusCode: 429, httpVersion: nil, headerFields: ["Retry-After": "3"])

        #expect(throws: ScanUploadError.unexpectedAnswer) {
            _ = try URLSessionScanTasks.result(request: request, response: elsewhere, body: Data(), error: nil).get()
        }
        let answer = try URLSessionScanTasks.result(request: request, response: here, body: Data(), error: nil).get()
        #expect(answer == ScanFileAnswer(status: 429, body: Data(), retryAfter: 3))
        #expect(throws: URLError.self) {
            _ = try URLSessionScanTasks.result(request: request, response: nil, body: Data(), error: URLError(.timedOut)).get()
        }
    }

    @Test func mobileDataIsUsedOnlyWhenAllowed() {
        #expect(ScanNetwork.wifi.allows(cellular: false))
        #expect(!ScanNetwork.cellular.allows(cellular: false))
        #expect(ScanNetwork.cellular.allows(cellular: true))
        #expect(!ScanNetwork.none.allows(cellular: true))
    }

    @Test func aFileRequestIsCompleteWhenMadeKeyIncluded() async throws {
        let (session, base) = StubURLProtocol.session { _ in (200, Data()) }
        var api = ScanUploadAPI(client: ScanUploadKit.client(session, base), wallId: ScanUploadKit.wall)
        api.allowsCellular = false
        let file = ScanUploadFile(name: "video/seg0-000.mov", bytes: 10, sha256: String(repeating: "a", count: 64), url: URL(filePath: "/x"))

        let request = try await api.fileRequest(scanId: UUID(), file: file)

        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_k")
        #expect(!request.allowsCellularAccess)
        #expect(!request.allowsExpensiveNetworkAccess)
    }
}

/// The newest report of a run wins, whatever order the reports arrive in.
struct LatestProgressTests {
    @Test func anOlderReportArrivingLateIsDropped() {
        let latest = LatestProgress()
        let newer = ScanUploadProgress(phase: .sending, sentBytes: 900, totalBytes: 1_000, filesLeft: 1, sequence: 7)

        latest.set(newer)
        latest.set(ScanUploadProgress(phase: .sending, sentBytes: 100, totalBytes: 1_000, filesLeft: 9, sequence: 3))

        #expect(latest.current == newer)
    }
}
