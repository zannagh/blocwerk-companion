import SwiftUI

/// The uploads of a wall (or one boulder's clips): progress while they go, the sentence when they stop.
struct UploadListView: View {
    let wallId: UUID
    var boulderId: UUID?
    var photosOnly = false

    @Environment(UploadCenter.self) private var center
    @Environment(InstanceStore.self) private var instances

    private var activeInstance: String? {
        instances.client.map { WallCaches.partition(for: $0.baseURL) }
    }

    var body: some View {
        let jobs = center.jobs(wallId: wallId, boulderId: boulderId, photosOnly: photosOnly)
        if !jobs.isEmpty {
            VStack(spacing: BWSpace.m) {
                ForEach(jobs) { job in
                    UploadRowView(
                        job: job, cancel: { center.cancel(job.id) },
                        retry: {
                            if let client = instances.client {
                                Task { await center.retry(job.id, client: client) }
                            }
                        },
                        dismiss: { center.dismiss(job.id) },
                        waitingFor: job.instance == activeInstance || job.instanceHost.isEmpty ? nil : job.instanceHost)
                }
            }
        }
    }
}
