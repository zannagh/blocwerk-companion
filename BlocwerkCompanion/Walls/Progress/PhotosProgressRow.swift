import SwiftUI

struct PhotosProgressRow: View {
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
            Text(photos.total > 0 ? "\(photos.done) of \(photos.total) photos" : (photos.isRunning ? "Working" : "Waiting to start"))
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }
}
