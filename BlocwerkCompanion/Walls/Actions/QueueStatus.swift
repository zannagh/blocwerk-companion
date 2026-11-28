import SwiftUI

/// What waits to be sent from this boulder, and the last refusal.
struct QueueStatus: View {
    let waiting: Int
    let failure: String?

    var body: some View {
        if let failure {
            BWNotice(text: failure, kind: .danger)
        }
        if waiting > 0 {
            Label(
                waiting == 1 ? "1 change waiting to sync" : "\(waiting) changes waiting to sync",
                systemImage: "arrow.triangle.2.circlepath")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }
}
