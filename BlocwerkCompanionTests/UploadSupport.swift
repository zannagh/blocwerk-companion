import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

/// Shared by the upload suites.
@MainActor
enum UploadTestKit {
    static let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    static let boulder = UUID(uuidString: "745CF9E7-78CD-40B7-BC70-6CE9F2E76E8E")!

    /// Who the kit's client signs in.
    static let reader = MarkReader(accountId: nil, keyTag: MarkReader.tag(of: "bwk_k"))

    static func client(_ base: String = "https://x.test") -> APIClient {
        APIClient(baseURL: URL(string: base)!, authorizer: BearerAuthorizer(key: "bwk_k"))
    }

    static func job(video: Bool = false, bytes: Int64 = 1_000, instance: String? = nil) throws -> UploadJob {
        let file = UploadFiles.newBodyFile()
        try Data(repeating: 7, count: 16).write(to: file)
        return UploadJob(
            id: UUID(), target: video ? .betaVideo(wallId: wall, boulderId: boulder) : .wallPhoto(wallId: wall),
            instance: instance ?? WallCaches.partition(for: URL(string: "https://x.test")!), instanceHost: "x.test",
            title: "Clip", bodyFile: file, boundary: "bwk-b", byteCount: bytes, createdAt: .now)
    }

    static func outcomeStore() -> UploadOutcomeStore {
        UploadOutcomeStore(file: FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).json"))
    }

    static func center(
        _ transport: FakeUploadTransport = FakeUploadTransport(), store: MemoryUploadStore = MemoryUploadStore(),
        outcomes: UploadOutcomeStore = outcomeStore()
    ) -> UploadCenter {
        UploadCenter(transport: transport, store: store, outcomes: outcomes)
    }
}

extension UploadCenter {
    /// As the kit's reader.
    func enqueue(_ job: UploadJob, client: APIClient) async {
        await enqueue(job, client: client, reader: UploadTestKit.reader)
    }

    func retry(_ id: UUID, client: APIClient) async {
        await retry(id, client: client, reader: UploadTestKit.reader)
    }
}

extension UploadOutcome {
    /// An answer with a status (and perhaps a body), or without one when `error` is given.
    static func answer(
        _ jobId: UUID, status: Int? = nil, body: Data? = nil, retryAfter: Int? = nil, offOrigin: Bool = false,
        cancelled: Bool = false
    ) -> UploadOutcome {
        UploadOutcome(
            jobId: jobId, status: status, body: body, retryAfter: retryAfter, wasRedirectedOffOrigin: offOrigin,
            errorCode: status == nil ? -1 : nil, errorIsCancellation: cancelled)
    }
}

final class FakeUploadTransport: UploadTransport, @unchecked Sendable {
    private let state = Mutex<(started: [UUID], requests: [UploadRequestRecord], cancelled: [UUID], running: Set<UUID>, handler: (@Sendable (UploadEvent) -> Void)?)>(([], [], [], [], nil))

    var started: [UUID] { state.withLock { $0.started } }
    var requests: [UploadRequestRecord] { state.withLock { $0.requests } }
    var cancelled: [UUID] { state.withLock { $0.cancelled } }

    func setHandler(_ handler: @escaping @Sendable (UploadEvent) -> Void) {
        state.withLock { $0.handler = handler }
    }

    func start(jobId: UUID, request: URLRequest, bodyFile: URL) {
        state.withLock {
            $0.started.append(jobId)
            $0.requests.append(UploadRequestRecord(request: request, bodyFile: bodyFile))
            $0.running.insert(jobId)
        }
    }

    func cancel(jobId: UUID) {
        state.withLock { $0.cancelled.append(jobId) }
    }

    func runningJobs() async -> Set<UUID> {
        state.withLock { $0.running }
    }

    func setRunning(_ ids: Set<UUID>) {
        state.withLock { $0.running = ids }
    }
}

struct UploadRequestRecord: @unchecked Sendable {
    let request: URLRequest
    let bodyFile: URL
}

final class MemoryUploadStore: UploadStore, @unchecked Sendable {
    private let saved = Mutex<[UploadJob]>([])
    func load() -> [UploadJob] { saved.withLock { $0 } }
    func save(_ jobs: [UploadJob]) { saved.withLock { $0 = jobs } }
}
