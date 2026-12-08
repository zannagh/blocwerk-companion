import CryptoKit
import Foundation
import Testing
@testable import Blocwerk

/// A large file keeps going while the app is suspended: the background session starts the next chunk when one ends
/// well; after a relaunch mid-file the run waits for those chunks; and what an app kill left behind goes at launch.
struct ScanChunkChainTests {
    private let video = "video/seg0-000.mov"
    private let root = FileManager.default.temporaryDirectory.appending(path: "chain-\(UUID().uuidString)", directoryHint: .isDirectory)

    private func setUp() throws -> (ScanUploadFile, ScanTaskKey, URLRequest) {
        let package = try ScanUploadPackage.read(ScanUploadKit.package(large: 4_000))
        let file = try #require(package.files[video])
        try ScanChunkChain(file: file, chunkBytes: 1_500, origin: "https://x.test").save(video, scanId: package.scanId, root: root)
        ScanChunkInstance.set("https://x.test", root: root)
        let key = ScanTaskKey(origin: "https://x.test", wallId: ScanUploadKit.wall, scanId: package.scanId, name: "\(video)@0")
        var request = URLRequest(url: URL(string: "https://x.test/api/walls/w/scans/s/files/\(video)")!)
        request.setValue("Bearer bwk_test", forHTTPHeaderField: "Authorization")
        request.setValue("bytes 0-1499/4000", forHTTPHeaderField: "Content-Range")
        request.setValue("first", forHTTPHeaderField: "X-Chunk-SHA256")
        return (file, key, request)
    }

    private func answer(_ status: Int = 200, received: Int64, of bytes: Int64 = 4_000) -> Result<ScanFileAnswer, any Error> {
        let state = received >= bytes ? "received" : "partial"
        let body = #"{"bytes":\#(bytes),"receivedBytes":\#(received),"status":"\#(state)"}"#
        return .success(ScanFileAnswer(status: status, body: Data(body.utf8), retryAfter: nil))
    }

    @Test func aChunkTheInstanceTookStartsTheNextWithTheSameKey() throws {
        let (file, key, request) = try setUp()

        let step = try #require(ScanChunkChainer.next(after: key, request: request, result: answer(received: 1_500), root: root))

        #expect(step.key.name == "\(video)@1500")
        #expect(step.request.value(forHTTPHeaderField: "Content-Range") == "bytes 1500-2999/4000")
        #expect(step.request.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_test")
        let whole = try Data(contentsOf: file.url)
        let sha = SHA256.hash(data: whole[1_500..<3_000]).map { String(format: "%02x", $0) }.joined()
        #expect(step.request.value(forHTTPHeaderField: "X-Chunk-SHA256") == sha)
        #expect(try Data(contentsOf: step.file) == whole[1_500..<3_000])
    }

    @Test func nothingStartsAfterARefusalAFinishedFileOrWithoutAChain() throws {
        let (_, key, request) = try setUp()

        #expect(ScanChunkChainer.next(after: key, request: request, result: answer(409, received: 0), root: root) == nil)
        #expect(ScanChunkChainer.next(after: key, request: request, result: answer(received: 4_000), root: root) == nil)
        #expect(ScanChunkChainer.next(after: key, request: request, result: answer(received: 1_000), root: root) == nil)
        #expect(ScanChunkChainer.next(after: key, request: request, result: .failure(URLError(.networkConnectionLost)), root: root) == nil)
        ScanChunkChain.removeAll(scanId: key.scanId, root: root)
        #expect(ScanChunkChainer.next(after: key, request: request, result: answer(received: 1_500), root: root) == nil)
    }

    @Test func nothingStartsAfterASignOutOrASwitchOfInstance() throws {
        let (_, key, request) = try setUp()

        ScanChunkInstance.set("https://other.test", root: root)
        #expect(ScanChunkChainer.next(after: key, request: request, result: answer(received: 1_500), root: root) == nil)
        ScanChunkInstance.clear(nil, root: root)
        #expect(ScanChunkChainer.next(after: key, request: request, result: answer(received: 1_500), root: root) == nil)
        ScanChunkInstance.set("https://x.test", root: root)
        #expect(ScanChunkChainer.next(after: key, request: request, result: answer(received: 1_500), root: root) != nil)
    }

    @Test func stoppingAnInstanceRemovesItsChainsBeforeItCancelsWithTheSessionHeld() async throws {
        let (file, key, _) = try setUp()
        var elsewhere = key
        elsewhere.scanId = UUID()
        try ScanChunkChain(file: file, chunkBytes: 1_500, origin: "https://other.test").save(video, scanId: elsewhere.scanId, root: root)
        let tasks = FakeScanTasks(chainRoot: root)
        let sender = ScanBackgroundSender(tasks: tasks)

        await sender.stopAll(origin: "https://x.test", root: root)

        #expect(tasks.cancelAllCalls.map(\.gateHeld) == [true])
        #expect(tasks.cancelAllCalls.map(\.chainsLeft) == [1])
        #expect(ScanChunkChain.load(video, scanId: key.scanId, root: root) == nil)
        #expect(ScanChunkChain.load(video, scanId: elsewhere.scanId, root: root) != nil)
        #expect(ScanChunkInstance.current(root: root) == nil)
        #expect(!tasks.chainGate.isHeld)

        await sender.stopAll(origin: nil, root: root)
        #expect(tasks.cancelAllCalls.last?.chainsLeft == 0)
        try ScanChunkChain(file: file, chunkBytes: 1_500, origin: "https://x.test").save(video, scanId: key.scanId, root: root)
        await sender.stop(scanId: key.scanId, root: root)
        #expect(tasks.cancelAllCalls.last.map { $0.gateHeld && $0.chainsLeft == 0 } == true)
    }

    @Test func aStopWaitsForAChainStepUnderWayAndNoStepStartsWhileItHolds() async throws {
        let gate = ScanChainGate()
        let stepDone = Recorder<Bool>()
        let stepRunning = Recorder<Bool>()
        let step = Thread {
            gate.whenOpen {
                _ = stepRunning.add(true)
                Thread.sleep(forTimeInterval: 0.3)
                _ = stepDone.add(true)
            }
        }
        step.start()
        #expect(await eventually { !stepRunning.all.isEmpty })

        gate.hold()

        // The step under way had started its task before the hold returned: a cancel after it finds that task.
        #expect(stepDone.all == [true])
        #expect(gate.whenOpen { Issue.record("a step started while a stop held the gate") } == false)
        gate.release()
        #expect(gate.whenOpen {})
    }

    @Test func nothingStartsWhileAnotherTaskSendsTheSameFile() {
        let key = ScanTaskKey(origin: "https://x.test", wallId: UUID(), scanId: UUID(), name: "\(video)@0")
        var other = key
        other.name = "\(video)@1500"

        #expect(ScanChunkChainer.isBusy(key, file: video, taskId: 1, running: [ScanRunningTask(id: 2, key: other, allowsExpensive: true)]))
        #expect(!ScanChunkChainer.isBusy(key, file: video, taskId: 1, running: [ScanRunningTask(id: 1, key: key, allowsExpensive: true)]))
    }

    @Test func aLaunchKeepsOnlyTheFilesARunningTaskStillUses() throws {
        let manager = FileManager.default
        let uploading = UUID()
        let done = UUID()
        let folder = ScanChunkFiles.folder(scanId: uploading, root: root)
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        try manager.createDirectory(at: ScanChunkFiles.folder(scanId: done, root: root), withIntermediateDirectories: true)
        let names = ["video~seg0-000.mov-0.chunk", "video~seg0-000.mov-1500.chunk", "video~seg0-000.mov.chain", "mesh~m.ply-0.chunk", "mesh~m.ply.chain"]
        for name in names {
            try Data([1]).write(to: folder.appending(path: name))
        }
        let running = [ScanTaskKey(origin: "https://x.test", wallId: UUID(), scanId: uploading, name: "\(video)@1500")]

        ScanChunkSweep.sweep(root: root, uploading: [uploading], running: running)

        let left = try manager.contentsOfDirectory(atPath: folder.path(percentEncoded: false)).sorted()
        #expect(left == ["video~seg0-000.mov-1500.chunk", "video~seg0-000.mov.chain"])
        ScanChunkInstance.set("https://x.test", root: root)
        ScanChunkSweep.sweep(root: root, uploading: [uploading], running: running)
        #expect(ScanChunkInstance.current(root: root) == "https://x.test")
        #expect(!manager.fileExists(atPath: ScanChunkFiles.folder(scanId: done, root: root).path(percentEncoded: false)))
    }

    @Test func aRelaunchMidChunkWaitsForTheChunksTheSessionStartedAfterIt() async throws {
        let tasks = FakeScanTasks()
        let scanId = UUID()
        let key = { (name: String) in ScanTaskKey(origin: "https://x.test", wallId: UUID(), scanId: scanId, name: name) }
        let first = key("\(video)@1500")
        tasks.setRunning([ScanRunningTask(id: 7, key: first, allowsExpensive: false)])
        let sender = ScanBackgroundSender(tasks: tasks)
        let progress = Recorder<Int64>()
        let video = video
        let waiting = Task { try await sender.finishRunning(scanId: scanId, file: video) { _ = progress.add($0) } }
        try await Task.sleep(for: .milliseconds(100))

        tasks.report(first, sent: 500)
        // The session starts the next chunk as the first ends.
        let next = key("\(video)@3000")
        tasks.add(ScanRunningTask(id: 8, key: next, allowsExpensive: false))
        tasks.end(first, taskId: 7, answer(received: 3_000))
        try await Task.sleep(for: .milliseconds(100))
        tasks.report(next, sent: 400)
        tasks.end(next, taskId: 8, answer(received: 4_000))

        _ = try await waiting.value
        #expect(progress.all == [2_000, 3_400])
        #expect(tasks.started.isEmpty && tasks.cancelled.isEmpty)
    }
}
