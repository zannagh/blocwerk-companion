import SwiftUI

/// "Continue scanning" from a wall's page: the scan steps of a wall made with "Create Wall and scan", picked up where
/// they were left.
struct ScanFirstContinuePage: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    /// Read once: the steps clear the memory as the upload starts, and the page stays on them.
    @State private var pending: ScanFirstPending??

    var body: some View {
        BWPage {
            BWPageTitle("Scan the wall")
            switch pending {
            case .some(.some(let pending)):
                WallScanFirstView(pending: pending)
            case .some(.none):
                BWEmptyState(
                    title: "No scan is waiting",
                    message: "This wall's scan was uploaded or set aside. Its 3D scans are in the wall's settings.")
            case .none:
                EmptyView()
            }
        }
        .task(id: ScanFirstOwner(instance: instances.active, account: auth.readerId)) {
            if pending == nil, let owner = ScanFirstOwner(instance: instances.active, account: auth.readerId) {
                pending = .some(ScanFirstMemory.app.pending(wallId, for: owner))
            }
        }
    }
}
