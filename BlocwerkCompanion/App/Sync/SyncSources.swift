import Foundation

/// Reads the actions waiting and refused from the queues of the active instance: the mark queue (ascents, ratings,
/// favourites) and the uploads. Reading only; the pill's Retry and Dismiss go through `retry` and `dismiss`.
@MainActor
enum SyncSources {
    static func read(
        instance: URL?, isSignedIn: Bool, isOnline: Bool, queue: MarkQueue?, reader: MarkReader = MarkReader(),
        jobs: [UploadJob]
    ) -> SyncSnapshot {
        let partition = instance.map(WallCaches.partition(for:))
        let ours = jobs.filter { $0.instance == partition && reader.owns($0) }
        let waitingMarks = queue?.own.count ?? instance.map { MarkQueues.unsentCount(for: $0, reader: reader) } ?? 0
        var rejected: [SyncRejection] = []
        for refusal in queue?.refusals ?? [] {
            rejected.append(SyncRejection(id: "mark:\(refusal.id.uuidString)", kind: refusal.kind, message: refusal.message))
        }
        for job in ours {
            if case .failed(let message, let permanent) = job.state, permanent {
                rejected.append(SyncRejection(id: job.id.uuidString, kind: "Upload", message: "\(job.title): \(message)"))
            }
        }
        return SyncSnapshot(
            isOnline: isOnline, isSignedIn: isSignedIn, pending: waitingMarks + ours.filter(\.isActive).count,
            rejected: rejected, needsUpdate: queue?.isHeldForUpdate ?? false)
    }

    /// The active instance's mark queue, if it has been opened.
    static func queue(for instance: URL?) -> MarkQueue? {
        instance.flatMap { MarkQueues.existing(for: WallCaches.partition(for: $0)) }
    }

    static func retry(instance: URL?) {
        queue(for: instance)?.flush()
    }

    /// Forgets one refused action (its × in the panel): a refused change or a refused upload.
    static func dismiss(_ rejectionId: String, instance: URL?, uploads: UploadCenter) {
        if rejectionId.hasPrefix("mark:"), let id = UUID(uuidString: String(rejectionId.dropFirst(5))) {
            queue(for: instance)?.dismissRefusal(id)
        } else if let id = UUID(uuidString: rejectionId) {
            uploads.dismiss(id)
        }
    }

    /// Forgets the refused actions that are listed (the refused uploads and every refused change).
    static func dismiss(instance: URL?, uploads: UploadCenter, reader: MarkReader) {
        queue(for: instance)?.dismissFailure()
        let partition = instance.map(WallCaches.partition(for:))
        for job in uploads.jobs where job.instance == partition && reader.owns(job) {
            if case .failed(_, true) = job.state {
                uploads.dismiss(job.id)
            }
        }
    }
}
