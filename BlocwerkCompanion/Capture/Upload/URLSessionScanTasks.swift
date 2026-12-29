import Foundation
import Synchronization

/// The background session for scan files (`me.zannagh.blocwerk.scans`), made once when this object is made, so two
/// lanes asking for it at once never make two sessions with one identifier. Names each task by its file, collects
/// answer bodies, and reports ends and progress to the sender. When a chunk ends well, the next chunk of its file starts
/// from here (`ScanChunkChainer`), so a large file goes on while the app is suspended. A background session follows redirects on its own; an
/// answer from another origin than the request counts as no answer.
final class URLSessionScanTasks: NSObject, ScanTaskRunning, URLSessionDataDelegate, @unchecked Sendable {
    static let identifier = "me.zannagh.blocwerk.scans"
    static let shared = URLSessionScanTasks()

    private struct State {
        var progress: (@Sendable (ScanTaskKey, Int64) -> Void)?
        var finished: (@Sendable (ScanTaskKey, Int, Result<ScanFileAnswer, any Error>) -> Void)?
        var bodies: [Int: Data] = [:]
        /// Ends still being handled (the next chunk being cut out and started).
        var handling = 0
        /// The system said every event is delivered while some were still handled: its handler waits for them.
        var eventsDelivered = false
    }

    private let state = Mutex(State())
    private var session: URLSession!
    let chainGate = ScanChainGate()

    override init() {
        super.init()
        let configuration = URLSessionConfiguration.background(withIdentifier: Self.identifier)
        configuration.sessionSendsLaunchEvents = true
        configuration.isDiscretionary = false
        configuration.waitsForConnectivity = true
        session = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
    }

    func setHandlers(
        progress: @escaping @Sendable (ScanTaskKey, Int64) -> Void,
        finished: @escaping @Sendable (ScanTaskKey, Int, Result<ScanFileAnswer, any Error>) -> Void
    ) {
        state.withLock {
            $0.progress = progress
            $0.finished = finished
        }
    }

    func running() async -> [ScanRunningTask] {
        await session.allTasks.compactMap { task in
            guard task.state == .running || task.state == .suspended, let key = ScanTaskKey(task.taskDescription) else {
                return nil
            }
            return ScanRunningTask(
                id: task.taskIdentifier, key: key, allowsExpensive: task.originalRequest?.allowsExpensiveNetworkAccess ?? true)
        }
    }

    func start(_ request: URLRequest, file: URL, key: ScanTaskKey) -> Int {
        let task = session.uploadTask(with: request, fromFile: file)
        task.taskDescription = key.text
        task.resume()
        return task.taskIdentifier
    }

    func cancelAll(where matches: @escaping @Sendable (ScanTaskKey) -> Bool) async {
        for task in await session.allTasks where ScanTaskKey(task.taskDescription).map(matches) ?? false {
            task.cancel()
        }
    }

    func cancel(taskId: Int) {
        session.getAllTasks { tasks in
            tasks.first { $0.taskIdentifier == taskId }?.cancel()
        }
    }

    // MARK: URLSession delegates

    func urlSession(
        _ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        guard let key = ScanTaskKey(task.taskDescription) else {
            return
        }
        state.withLock { $0.progress }?(key, totalBytesSent)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        state.withLock { $0.bodies[dataTask.taskIdentifier, default: Data()].append(data) }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        let (body, finished) = state.withLock { ($0.bodies.removeValue(forKey: task.taskIdentifier) ?? Data(), $0.finished) }
        guard let key = ScanTaskKey(task.taskDescription) else {
            return
        }
        // Refused for the header of the build that made the task: as good as not sent, so the run sends it again.
        let isStale = (task.response as? HTTPURLResponse)?.statusCode == UpdateRequiredSignal.status
            && AppContract.isFromAnotherBuild(task.originalRequest)
        let result: Result<ScanFileAnswer, any Error> = isStale
            ? .failure(URLError(.networkConnectionLost))
            : Self.result(request: task.originalRequest?.url, response: task.response, body: body, error: error)
        // The next chunk starts before the end is reported, so the run's next send finds it running and takes it over.
        let request = task.originalRequest
        let taskId = task.taskIdentifier
        state.withLock { $0.handling += 1 }
        Task {
            let running = await self.running()
            self.chain(after: key, taskId: taskId, request: request, result: result, running: running)
            finished?(key, taskId, result)
            self.handled()
        }
    }

    /// One end is handled; the system's handler is called once the last one is, so the app is not suspended while the
    /// next chunk is still being started.
    private func handled() {
        let finish = state.withLock { s in
            s.handling -= 1
            defer { s.eventsDelivered = s.eventsDelivered && s.handling > 0 }
            return s.handling == 0 && s.eventsDelivered
        }
        if finish {
            BackgroundCompletions.finish(Self.identifier)
        }
    }

    /// Sends the file's next chunk when the instance took this one (see `ScanChunkChainer`), also with the app suspended
    /// or ended. A chunk the instance took is not sent again, so its file goes now.
    private func chain(
        after key: ScanTaskKey, taskId: Int, request: URLRequest?, result: Result<ScanFileAnswer, any Error>, running: [ScanRunningTask]
    ) {
        guard let (file, offset) = ScanChunkChainer.split(key.name), case .success(let answer) = result, answer.isStored else {
            return
        }
        try? FileManager.default.removeItem(at: ScanChunkFiles.url(of: file, start: offset, scanId: key.scanId))
        guard !ScanChunkChainer.isBusy(key, file: file, taskId: taskId, running: running) else {
            return
        }
        // The chain and the instance are checked, and the task started, in one step a stop cannot come between.
        chainGate.whenOpen {
            if let step = ScanChunkChainer.next(after: key, request: request, result: result) {
                _ = start(step.request, file: step.file, key: step.key)
            }
        }
    }

    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        completionHandler(SameOriginRedirects.allows(from: task.originalRequest?.url, to: request.url) ? request : nil)
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        let waits = state.withLock { s in
            s.eventsDelivered = s.handling > 0
            return s.eventsDelivered
        }
        if !waits {
            BackgroundCompletions.finish(Self.identifier)
        }
    }

    /// The answer, or the error of a task without one. An answer from another origin than the request is no answer.
    static func result(
        request: URL?, response: URLResponse?, body: Data, error: (any Error)?
    ) -> Result<ScanFileAnswer, any Error> {
        guard let http = response as? HTTPURLResponse else {
            return .failure(error ?? URLError(.badServerResponse))
        }
        if let final = http.url, !SameOriginRedirects.allows(from: request, to: final) {
            return .failure(ScanUploadError.unexpectedAnswer)
        }
        return .success(ScanFileAnswer(
            status: http.statusCode, body: body, retryAfter: http.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) }))
    }
}
