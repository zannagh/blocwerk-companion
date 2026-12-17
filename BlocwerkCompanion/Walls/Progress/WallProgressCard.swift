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
    func rows(_ progress: OnboardingProgress) -> some View {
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
