import Foundation
import Testing
@testable import Blocwerk

/// The background sender's bookkeeping, on a session the test drives: start or adopt a file's task, answers that come
/// early, and pauses that stop exactly the task they should.
@MainActor
struct ScanBackgroundSenderTests {
    private let scanId = UUID()
    private let wallId = UUID()
    private let file = ScanUploadFile(name: "video/seg0-000.mov", bytes: 10, sha256: "", url: URL(filePath: "/tmp/x.mov"))
    private let ok = ScanFileAnswer(status: 200, body: Data(), retryAfter: nil)

    private var key: ScanTaskKey { ScanTaskKey(origin: "https://x.test", wallId: wallId, scanId: scanId, name: file.name) }

    private func request(cellular: Bool = false) -> URLRequest {
        var request = URLRequest(url: URL(string: "https://x.test/api/walls/\(wallId.uuidString.lowercased())/scans/\(scanId.uuidString.lowercased())/files/\(file.name)")!)
        request.allowsExpensiveNetworkAccess = cellular
        return request
    }

    private func sending(_ sender: ScanBackgroundSender, cellular: Bool = false) -> Task<ScanFileAnswer, any Error> {
        let request = request(cellular: cellular)
        let file = file
        return Task { try await sender.send(request, file: file) { _ in } }
    }

    @Test func aSendStartsATaskAndGetsItsAnswer() async throws {
        let tasks = FakeScanTasks()
        let send = sending(ScanBackgroundSender(tasks: tasks))

        #expect(await eventually { tasks.started.count == 1 })
        tasks.end(key, .success(ok))

        #expect(try await send.value == ok)
        #expect(tasks.started.first?.key == key)
    }

    @Test func aTaskStillRunningWithTheSameRuleIsWaitedForNotSentAgain() async throws {
        let tasks = FakeScanTasks()
        tasks.setRunning([ScanRunningTask(id: 7, key: key, allowsExpensive: false)])
        let send = sending(ScanBackgroundSender(tasks: tasks))

        try await Task.sleep(for: .milliseconds(100))
        tasks.end(key, .success(ok))

        #expect(try await send.value == ok)
        #expect(tasks.started.isEmpty)
    }

    @Test func aRunningTaskWithAnotherMobileDataRuleIsStoppedAndSentAnew() async throws {
        let tasks = FakeScanTasks()
        tasks.setRunning([ScanRunningTask(id: 7, key: key, allowsExpensive: true)])
        let send = sending(ScanBackgroundSender(tasks: tasks), cellular: false)

        #expect(await eventually { tasks.started.count == 1 })
        #expect(tasks.cancelled == [7])
        #expect(tasks.started.first?.allowsExpensive == false)
        tasks.end(key, .success(ok))
        #expect(try await send.value == ok)
    }

    @Test func anEndBeforeTheLookupReturnsStillReachesTheSend() async throws {
        let tasks = FakeScanTasks()
        tasks.holdLookups()
        let send = sending(ScanBackgroundSender(tasks: tasks))
        #expect(await eventually { tasks.lookupsWaiting == 1 })

        tasks.end(key, .success(ok))
        tasks.releaseLookups()

        #expect(try await send.value == ok)
        try await Task.sleep(for: .milliseconds(50))
        #expect(tasks.started.isEmpty)
    }

    @Test func aPauseStopsTheTaskTheSendStarted() async throws {
        let tasks = FakeScanTasks()
        let send = sending(ScanBackgroundSender(tasks: tasks))
        #expect(await eventually { tasks.started.count == 1 })

        send.cancel()

        await #expect(throws: CancellationError.self) { _ = try await send.value }
        #expect(tasks.cancelled == tasks.started.map(\.id))
    }

    @Test func aPauseStopsAnAdoptedTaskToo() async throws {
        let tasks = FakeScanTasks()
        tasks.setRunning([ScanRunningTask(id: 7, key: key, allowsExpensive: false)])
        let send = sending(ScanBackgroundSender(tasks: tasks))
        try await Task.sleep(for: .milliseconds(100))

        send.cancel()

        await #expect(throws: CancellationError.self) { _ = try await send.value }
        #expect(tasks.cancelled == [7])
    }

    @Test func aPauseDuringTheLookupStartsNothing() async throws {
        let tasks = FakeScanTasks()
        tasks.holdLookups()
        let send = sending(ScanBackgroundSender(tasks: tasks))
        #expect(await eventually { tasks.lookupsWaiting == 1 })

        send.cancel()
        await #expect(throws: CancellationError.self) { _ = try await send.value }
        tasks.releaseLookups()

        try await Task.sleep(for: .milliseconds(50))
        #expect(tasks.started.isEmpty)
    }

    @Test func theEndOfATaskCancelledByAPauseDoesNotReachTheNewSend() async throws {
        let tasks = FakeScanTasks()
        let sender = ScanBackgroundSender(tasks: tasks)
        let paused = sending(sender)
        #expect(await eventually { tasks.started.count == 1 })
        paused.cancel()
        await #expect(throws: CancellationError.self) { _ = try await paused.value }
        let resumed = sending(sender)
        #expect(await eventually { tasks.started.count == 2 })
        let (old, new) = (tasks.started[0].id, tasks.started[1].id)

        tasks.end(key, taskId: old, .failure(URLError(.cancelled)))
        try await Task.sleep(for: .milliseconds(100))
        tasks.end(key, taskId: new, .success(ok))

        #expect(try await resumed.value == ok)
        #expect(!tasks.cancelled.contains(new))
    }

    @Test func theEndOfAnOldTaskWithAnotherRuleDoesNotReachTheNewSend() async throws {
        let tasks = FakeScanTasks()
        tasks.setRunning([ScanRunningTask(id: 7, key: key, allowsExpensive: true)])
        let send = sending(ScanBackgroundSender(tasks: tasks), cellular: false)
        #expect(await eventually { tasks.started.count == 1 })

        tasks.end(key, taskId: 7, .success(ScanFileAnswer(status: 503, body: Data(), retryAfter: nil)))
        try await Task.sleep(for: .milliseconds(100))
        tasks.end(key, taskId: tasks.started[0].id, .success(ok))

        #expect(try await send.value == ok)
    }

    @Test func aTaskOfAnotherWallIsNotTakenOver() async throws {
        let tasks = FakeScanTasks()
        var elsewhere = key
        elsewhere.wallId = UUID()
        tasks.setRunning([ScanRunningTask(id: 7, key: elsewhere, allowsExpensive: false)])
        let send = sending(ScanBackgroundSender(tasks: tasks))

        #expect(await eventually { tasks.started.count == 1 })
        #expect(tasks.cancelled.isEmpty)
        tasks.end(key, .success(ok))
        #expect(try await send.value == ok)
    }

    @Test func stoppingAllCancelsTheTasksOfThatInstanceOnly() async {
        let tasks = FakeScanTasks()
        var elsewhere = key
        elsewhere.origin = "https://other.test"
        tasks.setRunning([ScanRunningTask(id: 1, key: key, allowsExpensive: false), ScanRunningTask(id: 2, key: elsewhere, allowsExpensive: false)])

        await ScanBackgroundSender(tasks: tasks).stopAll(origin: "https://x.test")

        #expect(tasks.runningKeys == [elsewhere])
    }

    @Test func stoppingAScanCancelsItsTasksAlsoThoseNoRunTookOver() async {
        let tasks = FakeScanTasks()
        var otherScan = key
        otherScan.scanId = UUID()
        tasks.setRunning([ScanRunningTask(id: 1, key: key, allowsExpensive: false), ScanRunningTask(id: 2, key: otherScan, allowsExpensive: false)])

        await ScanBackgroundSender(tasks: tasks).stop(scanId: scanId)

        #expect(tasks.runningKeys == [otherScan])
    }

    @Test func aChunkTaskFromBeforeARelaunchIsWaitedForBeforeTheFileGoesOn() async throws {
        let tasks = FakeScanTasks()
        var chunk = key
        chunk.name = "\(file.name)@1500"
        var other = key
        other.name = "video/seg0-001.mov@0"
        tasks.setRunning([ScanRunningTask(id: 7, key: chunk, allowsExpensive: false), ScanRunningTask(id: 8, key: other, allowsExpensive: false)])
        let sender = ScanBackgroundSender(tasks: tasks)
        let scanId = scanId
        let name = file.name
        let waiting = Task { try await sender.finishRunning(scanId: scanId, file: name) { _ in } }

        try await Task.sleep(for: .milliseconds(100))
        tasks.end(chunk, taskId: 7, .success(ok))

        _ = try await waiting.value
        #expect(tasks.cancelled.isEmpty)
    }

    @Test func aTakenOverTaskThatAlreadyEndedDoesNotHang() async throws {
        let tasks = FakeScanTasks()
        var chunk = key
        chunk.name = "\(file.name)@0"
        tasks.setRunning([ScanRunningTask(id: 7, key: chunk, allowsExpensive: false)])
        tasks.holdLookups()
        let sender = ScanBackgroundSender(tasks: tasks)
        let scanId = scanId
        let name = file.name
        let waiting = Task { try await sender.finishRunning(scanId: scanId, file: name) { _ in } }
        #expect(await eventually { tasks.lookupsWaiting == 1 })

        // The lookup finds the task; it ends before the waiter's check looks again.
        tasks.releaseLookups(keepHolding: true)
        #expect(await eventually { tasks.lookupsWaiting == 1 })
        tasks.setRunning([])
        tasks.releaseLookups()

        _ = try await waiting.value
    }

    @Test func pausingWhileWaitingForAChunkTaskStopsIt() async throws {
        let tasks = FakeScanTasks()
        var chunk = key
        chunk.name = "\(file.name)@1500"
        tasks.setRunning([ScanRunningTask(id: 7, key: chunk, allowsExpensive: false)])
        let sender = ScanBackgroundSender(tasks: tasks)
        let scanId = scanId
        let name = file.name
        let waiting = Task { try await sender.finishRunning(scanId: scanId, file: name) { _ in } }
        try await Task.sleep(for: .milliseconds(100))

        waiting.cancel()

        await #expect(throws: CancellationError.self) { try await waiting.value }
        #expect(tasks.cancelled == [7])
    }

    @Test func pausingOneOfTwoSendsOfAFileKeepsTheTaskForTheOther() async throws {
        let tasks = FakeScanTasks()
        let sender = ScanBackgroundSender(tasks: tasks)
        let first = sending(sender)
        #expect(await eventually { tasks.started.count == 1 })
        let second = sending(sender)
        try await Task.sleep(for: .milliseconds(100))

        first.cancel()
        await #expect(throws: CancellationError.self) { _ = try await first.value }
        tasks.end(key, .success(ok))

        #expect(try await second.value == ok)
        #expect(tasks.cancelled.isEmpty)
        #expect(tasks.started.count == 1)
    }
}
