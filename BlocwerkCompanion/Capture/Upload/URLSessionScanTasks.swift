import Foundation
import Synchronization

/// The background session for scan files (`me.zannagh.blocwerk.scans`), made once when this object is made, so two
/// lanes asking for it at once never make two sessions with one identifier. Names each task by its file, collects
/// answer bodies, and reports ends and progress to the sender. A background session follows redirects on its own; an
/// answer from another origin than the request counts as no answer.
final class URLSessionScanTasks: NSObject, ScanTaskRunning, URLSessionDataDelegate, @unchecked Sendable {
    static let identifier = "me.zannagh.blocwerk.scans"
    static let shared = URLSessionScanTasks()

    private struct State {
        var progress: (@Sendable (ScanTaskKey, Int64) -> Void)?
        var finished: (@Sendable (ScanTaskKey, Int, Result<ScanFileAnswer, any Error>) -> Void)?
        var bodies: [Int: Data] = [:]
        var systemCompletion: SystemCompletion?
    }

    private let state = Mutex(State())
    private var session: URLSession!

    override init() {
        super.init()
        let configuration = URLSessionConfiguration.background(withIdentifier: Self.identifier)
        configuration.sessionSendsLaunchEvents = true
        configuration.isDiscretionary = false
        configuration.waitsForConnectivity = true
        session = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
    }

    /// The system woke the app for this session: `completion` runs once its events are delivered.
    func keepForSystem(_ completion: SystemCompletion) {
        state.withLock { $0.systemCompletion = completion }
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
        let result = Self.result(request: task.originalRequest?.url, response: task.response, body: body, error: error)
        finished?(key, task.taskIdentifier, result)
    }

    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        completionHandler(SameOriginRedirects.allows(from: task.originalRequest?.url, to: request.url) ? request : nil)
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        let completion = state.withLock { state -> SystemCompletion? in
            defer { state.systemCompletion = nil }
            return state.systemCompletion
        }
        if let completion {
            DispatchQueue.main.async { completion.call() }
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
