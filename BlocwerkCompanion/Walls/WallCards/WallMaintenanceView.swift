import SwiftUI

/// The web's update-mode page: the whole wall is replaced by "This wall is currently being updated" for everyone but
/// the admin who runs the update.
struct WallMaintenanceView: View {
    let name: String

    var body: some View {
        BWPage {
            WallMaintenanceNotice(name: name)
        }
    }
}
