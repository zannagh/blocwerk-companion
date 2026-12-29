import Foundation
import Synchronization

/// Uploads through a background `URLSession`: the system sends the file after the app is suspended or even killed, and
/// relaunches the app to report the end (`handleEventsForBackgroundURLSession`, see `AppDelegate`).
///
/// A background session follows redirects on its own, without asking the delegate, so a redirect cannot be refused
/// here: the instance must never redirect these routes (it answers 401, 403, 404 and so on instead), and an answer
/// whose final address is on another origin than the request is treated as a failure, never as a stored upload. The
/// outcome is written to disk before the system is told the events are done.
final class BackgroundUploadTransport: NSObject, UploadTransport, URLSessionDataDelegate, @unchecked Sendable {
    static let shared = BackgroundUploadTransport()
    static let identifier = "me.zannagh.blocwerk.uploads"

    private let state = Mutex(BackgroundUploadState())
    private let redirects = SameOriginRedirects()
    private let outcomes: UploadOutcomeStore

    init(outcomes: UploadOutcomeStore = .shared) {
        self.outcomes = outcomes
        super.init()
    }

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
        let offOrigin = response?.url.map { !SameOriginRedirects.allows(from: task.originalRequest?.url, to: $0) } ?? false
        // Refused for the header of the build that made the task: as good as not sent.
        let isStale = response?.statusCode == UpdateRequiredSignal.status && AppContract.isFromAnotherBuild(task.originalRequest)
        let outcome = UploadOutcome(
            jobId: id, status: isStale ? nil : response?.statusCode, body: body,
            retryAfter: response?.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) },
            wasRedirectedOffOrigin: offOrigin, errorCode: (error as NSError?)?.code,
            errorIsCancellation: (error as? URLError)?.code == .cancelled, wasSentByOlderApp: isStale)
        // On disk first: the system may suspend or end the app as soon as it is told the events are done.
        outcomes.add(outcome)
        emit(.finished(outcome))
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
