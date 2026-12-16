import SwiftUI

/// "Continue scanning" from a wall's page: the scan steps of a wall made with "Create Wall and scan", picked up where
/// they were left.
struct ScanFirstContinuePage: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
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
        .onAppear {
            if pending == nil {
                pending = .some(ScanFirstMemory().load(for: instances.active).flatMap { $0.wallId == wallId ? $0 : nil })
            }
        }
    }
}
