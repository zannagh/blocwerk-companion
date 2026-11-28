import Foundation
import Synchronization

/// Uploads through a background `URLSession`: the system sends the file after the app is suspended or even killed, and
/// relaunches the app to report the end (`handleEventsForBackgroundURLSession`, see `AppDelegate`). A redirect to
/// another origin is refused, so the key never leaves the instance.
final class BackgroundUploadTransport: NSObject, UploadTransport, URLSessionDataDelegate, @unchecked Sendable {
    static let shared = BackgroundUploadTransport()
    static let identifier = "me.zannagh.blocwerk.uploads"

    private struct State {
        var handler: (@Sendable (UploadEvent) -> Void)?
        var bodies: [Int: Data] = [:]
        var systemCompletion: SystemCompletion?
    }

    private let state = Mutex(State())
    private let redirects = SameOriginRedirects()

    private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.background(withIdentifier: Self.identifier)
        configuration.sessionSendsLaunchEvents = true
        configuration.isDiscretionary = false
        configuration.waitsForConnectivity = true
        return URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
    }()

    func setHandler(_ handler: @escaping @Sendable (UploadEvent) -> Void) {
        state.withLock { $0.handler = handler }
    }

    /// The system woke the app for this session: the handler runs once its events are delivered.
    func keepForSystem(_ completion: SystemCompletion) {
        state.withLock { $0.systemCompletion = completion }
        _ = session
    }

    func start(jobId: UUID, request: URLRequest, bodyFile: URL) {
        let task = session.uploadTask(with: request, fromFile: bodyFile)
        task.taskDescription = jobId.uuidString
        task.resume()
    }

    func cancel(jobId: UUID) {
        session.getAllTasks { tasks in
            tasks.first { $0.taskDescription == jobId.uuidString }?.cancel()
        }
    }

    func runningJobs() async -> Set<UUID> {
        let tasks = await session.allTasks
        return Set(tasks.filter { $0.state == .running || $0.state == .suspended }.compactMap { $0.taskDescription.flatMap(UUID.init(uuidString:)) })
    }

    // MARK: URLSession delegates

    func urlSession(
        _ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        guard let id = jobId(of: task), totalBytesExpectedToSend > 0 else {
            return
        }
        emit(.progress(jobId: id, fraction: Double(totalBytesSent) / Double(totalBytesExpectedToSend)))
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        state.withLock { $0.bodies[dataTask.taskIdentifier, default: Data()].append(data) }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        let body = state.withLock { $0.bodies.removeValue(forKey: task.taskIdentifier) }
        guard let id = jobId(of: task) else {
            return
        }
        let response = task.response as? HTTPURLResponse
        let retryAfter = response?.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) }
        emit(.finished(jobId: id, status: response?.statusCode, body: body, retryAfter: retryAfter, error: error))
    }

    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        redirects.urlSession(session, task: task, willPerformHTTPRedirection: response, newRequest: request, completionHandler: completionHandler)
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

    private func jobId(of task: URLSessionTask) -> UUID? {
        task.taskDescription.flatMap(UUID.init(uuidString:))
    }

    private func emit(_ event: UploadEvent) {
        state.withLock { $0.handler }?(event)
    }
}
