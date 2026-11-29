import SwiftUI

/// The web's update-mode page: the whole wall is replaced by "This wall is currently being updated" for everyone but
/// its admins while an update runs.
struct WallMaintenanceView: View {
    let name: String

    var body: some View {
        BWPage {
            BWEmptyState(
                title: "This wall is currently being updated",
                message: "\(name) is being updated right now. Please check back in a little while.") {
                Image(systemName: "wrench.and.screwdriver")
                    .font(.system(size: 34))
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }
}
