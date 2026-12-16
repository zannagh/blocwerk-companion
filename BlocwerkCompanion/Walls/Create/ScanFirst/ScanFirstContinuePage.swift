import SwiftUI

/// "Continue scanning" from a wall's page: the scan steps of a wall made with "Create Wall and scan", picked up where
/// they were left.
struct ScanFirstContinuePage: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    /// Read once: the steps clear the memory as the upload starts, and the page stays on them.
    @State private var pending: ScanFirstPending??

    /// Nil while the instance or the signed-in account is not known: nothing can be waiting for them.
    private var owner: ScanFirstOwner? {
        ScanFirstOwner(instance: instances.active, account: auth.readerId)
    }

    private var noScanWaiting: some View {
        BWEmptyState(
            title: "No scan is waiting",
            message: "This wall's scan was uploaded or set aside. Its 3D scans are in the wall's settings.")
    }

    var body: some View {
        BWPage {
            BWPageTitle("Scan the wall")
            switch pending {
            case .some(.some(let pending)):
                WallScanFirstView(pending: pending)
            case .some(.none):
                noScanWaiting
            case .none where owner == nil:
                noScanWaiting
            case .none:
                EmptyView()
            }
        }
        .task(id: owner) {
            if pending == nil, let owner {
                pending = .some(ScanFirstMemory.app.pending(wallId, for: owner))
            }
        }
    }
}
