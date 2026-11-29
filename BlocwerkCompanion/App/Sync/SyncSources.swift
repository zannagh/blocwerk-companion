import Foundation

/// Reads the actions waiting and refused from the queues of the active instance: the mark queue (ascents, ratings,
/// favourites) and the uploads. Reading only; the pill's Retry and Dismiss go through `retry` and `dismiss`.
@MainActor
enum SyncSources {
    static func read(
        instance: URL?, isSignedIn: Bool, isOnline: Bool, queue: MarkQueue?, jobs: [UploadJob]
    ) -> SyncSnapshot {
        let partition = instance.map(WallCaches.partition(for:))
        let ours = jobs.filter { $0.instance == partition }
        let waitingMarks = queue?.entries.count ?? instance.map(MarkQueues.unsentCount(for:)) ?? 0
        var rejected: [SyncRejection] = []
        if let failure = queue?.failure {
            rejected.append(SyncRejection(id: "marks", kind: "Change", message: failure))
        }
        for job in ours {
            if case .failed(let message, let permanent) = job.state, permanent {
                rejected.append(SyncRejection(id: job.id.uuidString, kind: "Upload", message: "\(job.title): \(message)"))
            }
        }
        return SyncSnapshot(
            isOnline: isOnline, isSignedIn: isSignedIn, pending: waitingMarks + ours.filter(\.isActive).count,
            rejected: rejected)
    }

    /// The active instance's mark queue, if it has been opened.
    static func queue(for instance: URL?) -> MarkQueue? {
        instance.flatMap { MarkQueues.existing(for: WallCaches.partition(for: $0)) }
    }

    static func retry(instance: URL?) {
        queue(for: instance)?.flush()
    }

    /// Forgets the refused actions that are listed (the refused uploads and the last refused change).
    static func dismiss(instance: URL?, uploads: UploadCenter) {
        queue(for: instance)?.dismissFailure()
        let partition = instance.map(WallCaches.partition(for:))
        for job in uploads.jobs where job.instance == partition {
            if case .failed(_, true) = job.state {
                uploads.dismiss(job.id)
            }
        }
    }
}
