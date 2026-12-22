import SwiftUI

/// The uploads of a wall (or one boulder's clips): progress while they go, the sentence when they stop.
struct UploadListView: View {
    let wallId: UUID
    var boulderId: UUID?
    var photosOnly = false

    @Environment(UploadCenter.self) private var center
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth

    private var activeInstance: String? {
        instances.client.map { WallCaches.partition(for: $0.baseURL) }
    }

    var body: some View {
        let jobs = center.jobs(wallId: wallId, boulderId: boulderId, photosOnly: photosOnly, reader: auth.markReader)
        if !jobs.isEmpty {
            VStack(spacing: BWSpace.m) {
                ForEach(jobs) { job in
                    UploadRowView(
                        job: job, cancel: { center.cancel(job.id) },
                        retry: {
                            if let client = instances.client {
                                Task { await center.retry(job.id, client: client, reader: auth.markReader) }
                            }
                        },
                        dismiss: { center.dismiss(job.id) },
                        waitingFor: job.instance == activeInstance || job.instanceHost.isEmpty ? nil : job.instanceHost)
                }
            }
        }
    }
}
