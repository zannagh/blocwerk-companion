import Foundation
import Observation

/// Every upload of this iPhone: the jobs on screen (progress, cancel, retry, dismiss) and the way they end. Jobs are
/// kept across launches; the transport keeps sending while the app is suspended.
@MainActor
@Observable
final class UploadCenter {
    private(set) var jobs: [UploadJob]
    /// Counts the uploads that were stored, so a screen showing the gallery or the clips reloads.
    private(set) var storedCount = 0

    private let transport: any UploadTransport
    private let store: any UploadStore

    init(
        transport: any UploadTransport = BackgroundUploadTransport.shared, store: any UploadStore = FileUploadStore(),
        seed: [UploadJob] = []
    ) {
        self.transport = transport
        self.store = store
        jobs = seed + store.load().map { job in
            var job = job
            job.progress = 0
            return job
        }
        transport.setHandler { [weak self] event in
            Task { @MainActor in self?.handle(event) }
        }
    }

    /// The jobs for a wall (all, or only its photos), or for one boulder's clips.
    func jobs(wallId: UUID, boulderId: UUID? = nil, photosOnly: Bool = false) -> [UploadJob] {
        jobs.filter { job in
            guard job.target.wallId == wallId, !(photosOnly && job.target.isVideo) else {
                return false
            }
            guard let boulderId else {
                return true
            }
            if case .betaVideo(_, let id) = job.target {
                return id == boulderId
            }
            return false
        }
    }

    /// Starts sending `job` (made by `UploadPreparer`) with `client`'s key.
    func enqueue(_ job: UploadJob, client: APIClient) async {
        var job = job
        job.state = .uploading
        jobs.insert(job, at: 0)
        persist()
        await send(job.id, client: client)
    }

    func retry(_ id: UUID, client: APIClient) async {
        guard let index = index(of: id), jobs[index].canRetry else {
            return
        }
        jobs[index].state = .uploading
        jobs[index].progress = 0
        persist()
        await send(id, client: client)
    }

    func cancel(_ id: UUID) {
        guard let index = index(of: id), jobs[index].isActive else {
            return
        }
        transport.cancel(jobId: id)
        jobs[index].state = .failed(message: "Cancelled.", permanent: true)
        persist()
    }

    /// Takes a finished or failed job off the list and deletes its file.
    func dismiss(_ id: UUID) {
        guard let index = index(of: id), !jobs[index].isActive else {
            return
        }
        UploadFiles.remove(jobs[index].bodyFile)
        jobs.remove(at: index)
        persist()
    }

    /// At launch: a job that says it is uploading but that the system no longer knows was interrupted; it can be tried
    /// again with the same key.
    func reconcile() async {
        let running = await transport.runningJobs()
        for index in jobs.indices where jobs[index].state == .uploading && !running.contains(jobs[index].id) {
            jobs[index].state = .failed(message: "The upload was interrupted. Try again.", permanent: false)
        }
        persist()
    }

    func handle(_ event: UploadEvent) {
        switch event {
        case .progress(let id, let fraction):
            if let index = index(of: id), jobs[index].state == .uploading {
                jobs[index].progress = min(max(fraction, 0), 1)
            }
        case .finished(let id, let status, let body, let retryAfter, let error):
            finish(id, status: status, body: body, retryAfter: retryAfter, error: error)
        }
    }

    private func send(_ id: UUID, client: APIClient) async {
        guard let index = index(of: id) else {
            return
        }
        do {
            let request = try await UploadRequestFactory.make(for: jobs[index], client: client)
            transport.start(jobId: id, request: request, bodyFile: jobs[index].bodyFile)
        } catch {
            if let index = self.index(of: id) {
                jobs[index].state = UploadError.message(for: error)
                persist()
            }
        }
    }

    private func finish(_ id: UUID, status: Int?, body: Data?, retryAfter: Int?, error: (any Error)?) {
        // A job the member cancelled already says so; the transport's "cancelled" answer changes nothing.
        guard let index = index(of: id), jobs[index].isActive else {
            return
        }
        if let status, (200..<300).contains(status) {
            UploadFiles.remove(jobs[index].bodyFile)
            jobs[index].state = .done
            jobs[index].progress = 1
            storedCount += 1
        } else if let status {
            jobs[index].state = UploadError.state(status: status, body: body, retryAfter: retryAfter, isVideo: jobs[index].target.isVideo)
        } else if let error {
            jobs[index].state = UploadError.message(for: error)
        }
        persist()
    }

    private func index(of id: UUID) -> Int? {
        jobs.firstIndex { $0.id == id }
    }

    private func persist() {
        store.save(jobs.filter { $0.state != .done })
    }
}
