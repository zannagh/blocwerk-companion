import Foundation
import Synchronization

/// Sends the large files of a scan (video pieces, the mesh) through a background session (`URLSessionScanTasks`): the
/// system goes on sending while the app is suspended and relaunches it when they end. The request is kept as it was
/// made, its key already in the header, so nothing has to read the key later (with the Face ID lock on it could not).
///
/// A file whose task is still running from before a relaunch, or from a paused run, is not sent again: the send waits
/// for that task, if it follows the same mobile data rule; one with another rule is stopped and sent anew. A task that
/// ended while nobody waited needs no record: the next begin asks the instance what it holds.
final class ScanBackgroundSender: ScanFileSending, Sendable {
    static let shared = ScanBackgroundSender(tasks: URLSessionScanTasks.shared)

    private let tasks: any ScanTaskRunning
    private let book = Mutex(ScanTaskBook())

    init(tasks: any ScanTaskRunning) {
        self.tasks = tasks
        tasks.setHandlers(
            progress: { [weak self] key, sent in self?.progress(key, sent) },
            finished: { [weak self] key, taskId, result in self?.finish(key, taskId: taskId, result) })
    }

    func send(
        _ request: URLRequest, file: ScanUploadFile, progress: @escaping @Sendable (Int64) -> Void
    ) async throws -> ScanFileAnswer {
        guard let key = request.url.flatMap({ ScanTaskKey(request: $0, name: file.name) }) else {
            throw ScanUploadError.unexpectedAnswer
        }
        let token = UUID()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { waiter in
                book.withLock { $0.wait(key, token: token, waiter, progress: progress) }
                Task { await self.startOrAdopt(key, token: token, request: request, file: file.url) }
            }
        } onCancel: {
            cancel(key, token: token)
        }
    }

    /// Takes over every running task of the file (a chunk `file@<start>`, or the whole file from an older version of the
    /// app) and waits for their ends, and for the chunks the session started by itself after them. Their answers do not
    /// matter: the instance's byte count, asked next, does. A task already waited for is not waited for again.
    @discardableResult
    func finishRunning(scanId: UUID, file: String, progress: @escaping @Sendable (Int64) -> Void) async throws -> Bool {
        var waited: Set<Int> = []
        while true {
            let running = await tasks.running().filter { task in
                task.key.scanId == scanId && (task.key.name == file || task.key.name.hasPrefix("\(file)@")) && !waited.contains(task.id)
            }
            guard !running.isEmpty else {
                return !waited.isEmpty
            }
            for task in running {
                waited.insert(task.id)
                let start = ScanChunkChainer.split(task.key.name)?.start ?? 0
                try await adopt(task) { progress(start + $0) }
            }
        }
    }

    private func adopt(_ task: ScanRunningTask, progress: @escaping @Sendable (Int64) -> Void) async throws {
        let token = UUID()
        let key = task.key
        _ = try? await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (waiter: ScanTaskBook.Waiter) in
                book.withLock { book in
                    book.wait(key, token: token, waiter, progress: progress)
                    book.own(task.id, token: token)
                }
                // It may have ended between the lookup and here: then nobody would report its end.
                Task {
                    if await !self.tasks.running().contains(where: { $0.id == task.id }) {
                        self.finish(key, taskId: task.id, .failure(URLError(.unknown)))
                    }
                }
            }
        } onCancel: {
            cancel(key, token: token)
        }
        try Task.checkCancellation()
    }

    /// Waits for a running task of the same file and rule, or starts one. Runs after the waiter is registered.
    private func startOrAdopt(_ key: ScanTaskKey, token: UUID, request: URLRequest, file: URL) async {
        let same = await tasks.running().filter { $0.key == key }
        let rule = request.allowsExpensiveNetworkAccess
        if let running = same.first(where: { $0.allowsExpensive == rule }) {
            // Adopted: a pause of this send stops it, as if this send had started it.
            book.withLock { book in
                if book.isWaiting(key, token: token) {
                    book.own(running.id, token: token)
                }
            }
            return
        }
        same.forEach { tasks.cancel(taskId: $0.id) }
        guard book.withLock({ $0.isWaiting(key, token: token) }) else {
            return
        }
        let taskId = tasks.start(request, file: file, key: key)
        let stillWaiting = book.withLock { book in
            guard book.isWaiting(key, token: token) else {
                return false
            }
            book.own(taskId, token: token)
            return true
        }
        if !stillWaiting {
            // The send was cancelled while its task was being made.
            tasks.cancel(taskId: taskId)
        }
    }

    /// Stops the background tasks of an instance, or all: after a sign-out or a switch of instance their requests carry
    /// a key that is no longer the one signed in. The runs waiting for them are cancelled by the center. The chains go
    /// first, with the session's next-chunk steps held, so a chunk ending meanwhile starts nothing the cancel misses.
    func stopAll(origin: String?, root: URL = ScanChunkFiles.root) async {
        tasks.chainGate.hold()
        defer { tasks.chainGate.release() }
        ScanChunkInstance.clear(origin, root: root)
        ScanChunkChain.removeAll(origin: origin, root: root)
        await tasks.cancelAll { origin == nil || $0.origin == origin }
    }

    /// Stops the background tasks of one scan, also those left from before a relaunch that no run took over; its
    /// chains go first, as for `stopAll`.
    func stop(scanId: UUID, root: URL = ScanChunkFiles.root) async {
        tasks.chainGate.hold()
        defer { tasks.chainGate.release() }
        ScanChunkChain.removeAll(scanId: scanId, root: root)
        await tasks.cancelAll { $0.scanId == scanId }
    }

    /// At launch, before any run: removes the chunk files and chains an app kill left behind, except those a task the
    /// system still sends uses, and the folders of scans that are not uploading any more. The session starts no next
    /// chunk meanwhile, so the tasks looked up are all there are and no new chunk file is swept away.
    func sweep(uploading: Set<UUID>, root: URL = ScanChunkFiles.root) async {
        tasks.chainGate.hold()
        defer { tasks.chainGate.release() }
        let running = await tasks.running().map(\.key)
        ScanChunkSweep.sweep(root: root, uploading: uploading, running: running)
    }

    private func cancel(_ key: ScanTaskKey, token: UUID) {
        let (resume, stop) = book.withLock { $0.cancel(key, token: token) }
        if let stop {
            tasks.cancel(taskId: stop)
        }
        resume?()
    }

    private func progress(_ key: ScanTaskKey, _ sent: Int64) {
        book.withLock { $0.progressHandlers(key) }.forEach { $0(sent) }
    }

    private func finish(_ key: ScanTaskKey, taskId: Int, _ result: Result<ScanFileAnswer, any Error>) {
        book.withLock { $0.finish(key, taskId: taskId, with: result) }.forEach { $0() }
    }
}
