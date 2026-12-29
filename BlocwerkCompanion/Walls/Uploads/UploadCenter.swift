import Foundation
import Observation

/// Every upload of this iPhone: the jobs on screen (progress, cancel, retry, dismiss) and the way they end. Jobs are
/// kept across launches; the transport keeps sending while the app is suspended.
@MainActor
@Observable
final class UploadCenter {
    var jobs: [UploadJob]
    /// Counts the uploads that were stored, so a screen showing the gallery or the clips reloads.
    private(set) var storedCount = 0

    /// The instance refused an upload until the account agrees to the community rules; the app shows the sheet.
    var onTermsRequired: (UploadJob) -> Void = { job in
        TermsRefusal.announce(owner: job.ownerId, partition: job.instance, anyOwner: job.ownerId == nil && job.ownerTag == nil)
    }

    /// Keys that were signed out since the app started: a clip still being prepared then is not sent any more.
    @ObservationIgnored var signedOutTags: Set<String> = []

    private let transport: any UploadTransport
    private let store: any UploadStore
    private let outcomes: UploadOutcomeStore

    init(
        transport: any UploadTransport = BackgroundUploadTransport.shared, store: any UploadStore = FileUploadStore(),
        outcomes: UploadOutcomeStore = .shared, seed: [UploadJob] = []
    ) {
        self.transport = transport
        self.store = store
        self.outcomes = outcomes
        jobs = seed + store.load().map { job in
            var job = job
            job.progress = 0
            return job
        }
        transport.setHandler { [weak self] event in
            Task { @MainActor in self?.handle(event) }
        }
    }

    /// The reader's jobs for a wall (all, or only its photos), or for one boulder's clips.
    func jobs(wallId: UUID, boulderId: UUID? = nil, photosOnly: Bool = false, reader: MarkReader) -> [UploadJob] {
        jobs.filter { job in
            guard reader.owns(job), job.target.wallId == wallId, !(photosOnly && job.target.isVideo) else {
                return false
            }
            return boulderId == nil || job.target.boulderId == boulderId
        }
    }

    /// Starts sending `job` (made by `UploadPreparer`) with `client`'s key, which is `reader`'s. One who signed out while
    /// it was being made ready does not send it any more; the clip is still in their library.
    func enqueue(_ job: UploadJob, client: APIClient, reader: MarkReader) async {
        if let tag = reader.keyTag, signedOutTags.contains(tag) {
            UploadFiles.remove(job.bodyFile)
            return
        }
        var job = job
        job.setOwner(reader)
        job.state = .uploading
        jobs.insert(job, at: 0)
        persist()
        await send(job.id, client: client)
    }

    /// The jobs of other instances than the active one: they wait, and run when that instance is active again.
    func jobs(
        wallId: UUID, boulderId: UUID? = nil, photosOnly: Bool = false, instance: String, reader: MarkReader
    ) -> [UploadJob] {
        jobs(wallId: wallId, boulderId: boulderId, photosOnly: photosOnly, reader: reader).filter { $0.instance == instance }
    }

    /// `client` signs with `reader`'s key: only their own uploads go with it.
    func retry(_ id: UUID, client: APIClient, reader: MarkReader) async {
        guard let index = index(of: id), jobs[index].canRetry, reader.owns(jobs[index]), jobs[index].instance == WallCaches.partition(for: client.baseURL) else {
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
        cancelTransfer(id)
        jobs[index].state = .failed(message: "Cancelled.", permanent: true)
        persist()
    }

    func cancelTransfer(_ id: UUID) {
        transport.cancel(jobId: id)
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

    /// At launch: first the outcomes the system reported while the app was away (they are on disk); then a job that
    /// still says it is uploading but that the system no longer knows was interrupted, and can be tried again with the
    /// same key. Files no job refers to are swept.
    func reconcile() async {
        for outcome in outcomes.all() {
            apply(outcome)
        }
        let running = await transport.runningJobs()
        for index in jobs.indices where jobs[index].state == .uploading && !running.contains(jobs[index].id) {
            jobs[index].state = .failed(message: "The upload was interrupted. Try again.", permanent: false)
        }
        persist()
        UploadFiles.sweep(keeping: Set(jobs.map(\.bodyFileName)))
    }

    func handle(_ event: UploadEvent) {
        switch event {
        case .progress(let id, let fraction):
            if let index = index(of: id), jobs[index].state == .uploading {
                jobs[index].progress = min(max(fraction, 0), 1)
            }
        case .finished(let outcome):
            apply(outcome)
        }
    }

    private func send(_ id: UUID, client: APIClient) async {
        guard let index = index(of: id) else {
            return
        }
        do {
            let request = try await UploadRequestFactory.make(for: jobs[index], client: client)
            // Signed out or cancelled while the request was made: the file may be gone.
            guard let index = self.index(of: id), jobs[index].isActive else {
                return
            }
            transport.start(jobId: id, request: request, bodyFile: jobs[index].bodyFile)
        } catch {
            if let index = self.index(of: id) {
                jobs[index].state = UploadError.message(for: error)
                persist()
            }
        }
    }

    /// Settles a job with how its upload ended, then forgets the outcome on disk.
    private func apply(_ outcome: UploadOutcome) {
        defer { outcomes.remove(outcome.jobId) }
        // A job the member cancelled already says so; the transport's "cancelled" answer changes nothing.
        guard let index = index(of: outcome.jobId), jobs[index].isActive else {
            return
        }
        if outcome.wasRedirectedOffOrigin {
            jobs[index].state = UploadError.redirected
        } else if let status = outcome.status, (200..<300).contains(status) {
            UploadFiles.remove(jobs[index].bodyFile)
            jobs[index].state = .done
            jobs[index].progress = 1
            storedCount += 1
        } else if let status = outcome.status {
            jobs[index].state = UploadError.state(
                status: status, body: outcome.body, retryAfter: outcome.retryAfter, isVideo: jobs[index].target.isVideo,
                isInGym: jobs[index].target.isInGym)
            if jobs[index].state == UploadError.needsTerms {
                onTermsRequired(jobs[index])
            }
        } else if outcome.wasSentByOlderApp == true {
            jobs[index].state = UploadError.sentByOlderApp
        } else {
            jobs[index].state = UploadError.transportFailure(isCancellation: outcome.errorIsCancellation)
        }
        persist()
    }

    private func index(of id: UUID) -> Int? {
        jobs.firstIndex { $0.id == id }
    }

    func persist() {
        store.save(jobs.filter { $0.state != .done })
    }
}
