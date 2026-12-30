import SwiftUI

/// On a new wall's page and next to its scan: the photos searched for holds, the outlines traced, and the scan with its
/// time estimate. Shown to wall admins only, and only while something is queued or running.
struct WallProgressCard: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: WallProgressModel?
    let wallId: UUID
    /// Inside another card: no card of its own.
    var embedded = false
    /// The photos' progress shows on the photo itself.
    var hidesPhotos = false
    /// Told what shows, nil for nothing.
    var tells: (OnboardingProgress?) -> Void = { _ in }

    var body: some View {
        // A stack, not a Group: without a view the task below would never run.
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            if let progress = shown {
                if embedded {
                    rows(progress)
                } else {
                    BWCard(title: "Setting up this wall") { rows(progress) }
                }
            }
        }
        // On the wall's page: the gap above, only with something to show (the page stacks this without spacing).
        .padding(.top, shown == nil || embedded ? 0 : BWSpace.xxl)
        .onChange(of: model?.progress, initial: true) { _, progress in tells(progress) }
        // Another wall: the old wall's numbers go at once. Not in the foreground: nothing is asked.
        .task(id: PollKey(wallId: wallId, isActive: scenePhase == .active)) {
            if model?.wallId != wallId {
                model = nil
            }
            guard scenePhase == .active, let client = instances.client else {
                return
            }
            let model = WallProgressModel(wallId: wallId, client: client)
            self.model = model
            await model.follow()
        }
    }
}

extension WallProgressCard {
    private var shown: OnboardingProgress? {
        guard let progress = model?.progress, !hidesPhotos || progress.scan != nil else {
            return nil
        }
        return progress
    }

    struct PollKey: Hashable {
        let wallId: UUID
        let isActive: Bool
    }

    @ViewBuilder
    func rows(_ progress: OnboardingProgress) -> some View {
        if !hidesPhotos, let photos = progress.holdDetection {
            PhotosProgressRow(title: "Finding holds in the photos", photos: photos)
        }
        if !hidesPhotos, let photos = progress.holdOutline {
            PhotosProgressRow(title: "Tracing the hold outlines", photos: photos)
        }
        if let scan = progress.scan {
            ScanProgressRow(scan: scan)
        }
    }
}
