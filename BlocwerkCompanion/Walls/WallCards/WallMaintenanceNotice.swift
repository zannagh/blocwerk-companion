import SwiftUI

/// The update-mode notice itself, for pages already inside a `BWPage` (the boulder page).
struct WallMaintenanceNotice: View {
    let name: String

    var body: some View {
        BWEmptyState(
            title: "This wall is currently being updated",
            message: "\(name) is being updated right now. Please check back in a little while.") {
            Image(systemName: "wrench.and.screwdriver")
                .font(.system(size: 34))
                .foregroundStyle(.bwTextSecondary)
        }
    }
}
