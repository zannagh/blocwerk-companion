import SwiftUI

/// On a new wall's page and next to its scan: the photos searched for holds, the outlines traced, and the scan with its
/// time estimate. Shown to wall admins only, and only while something is queued or running.
struct WallProgressCard: View {
    @Environment(InstanceStore.self) private var instances
    @State private var model: WallProgressModel?
    let wallId: UUID
    /// Inside another card: no card of its own.
    var embedded = false

    var body: some View {
        Group {
            if let progress = model?.progress {
                if embedded {
                    rows(progress)
                } else {
                    BWCard(title: "Setting up this wall") { rows(progress) }
                }
            }
        }
        .task(id: wallId) {
            guard let client = instances.client else {
                return
            }
            let model = WallProgressModel(wallId: wallId, client: client)
            self.model = model
            await model.follow()
        }
    }
}

extension WallProgressCard {
    @ViewBuilder
    fileprivate func rows(_ progress: OnboardingProgress) -> some View {
        if let photos = progress.holdDetection {
            PhotosProgressRow(title: "Finding holds in the photos", photos: photos)
        }
        if let photos = progress.holdOutline {
            PhotosProgressRow(title: "Tracing the hold outlines", photos: photos)
        }
        if let scan = progress.scan {
            ScanProgressRow(scan: scan)
        }
    }
}

private struct PhotosProgressRow: View {
    let title: String
    let photos: OnboardingProgress.Photos

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            Text(title).bwFont(.secondary).foregroundStyle(.bwText)
            if let fraction = photos.fraction {
                ProgressView(value: fraction)
            } else {
                ProgressView()
            }
            Text(photos.total > 0 ? "\(photos.done) of \(photos.total) photos" : "Waiting to start")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }
}

private struct ScanProgressRow: View {
    let scan: JobProgressItem

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            Text("Processing the scan").bwFont(.secondary).foregroundStyle(.bwText)
            if let percent = scan.percent {
                ProgressView(value: min(100, max(0, percent)), total: 100)
            } else {
                ProgressView()
            }
            Text(caption).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }

    private var caption: String {
        let parts = [scan.state == "queued" ? "Waiting for a scan computer" : scan.detail, OnboardingProgress.remaining(scan.etaSeconds)]
        return parts.compactMap { $0 }.joined(separator: " · ")
    }
}
