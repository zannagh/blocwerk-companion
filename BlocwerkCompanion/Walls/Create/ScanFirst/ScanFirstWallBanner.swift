import SwiftUI

/// On a wall's page: the wall was made with "Create Wall and scan" and its scan has not been uploaded yet.
struct ScanFirstWallBanner: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.wallDataSource) private var dataSource
    @Environment(\.showWallRoutes) private var showWallRoutes
    @State private var pending: ScanFirstPending?

    /// Once the scan is processed, the wall page's standing line tells of it and leads to its 3D model.
    private var waiting: ScanFirstPending? {
        pending?.proposalScanId == nil ? pending : nil
    }

    var body: some View {
        // A stack, not a Group: without a view the task below would never run.
        VStack(spacing: 0) {
            if let pending = waiting {
                ScanFirstResumeCard(
                    pending: pending, setAsideTitle: "Set the scan aside",
                    onContinue: { showWallRoutes([.wall(wallId), .scanFirst(wallId)]) },
                    onSetAside: {
                        ScanFirstMemory.app.clear(wallId)
                        self.pending = nil
                    })
            }
        }
        // The gap above, only with something to show (the page stacks this without spacing).
        .padding(.top, waiting == nil ? 0 : BWSpace.xxl)
        // Offered only while the wall is still the reader's to manage and still has no 3D model; else forgotten.
        .task(id: ScanFirstOwner(instance: instances.active, account: auth.readerId)) {
            guard let owner = ScanFirstOwner(instance: instances.active, account: auth.readerId),
                  let entry = ScanFirstMemory.app.pending(wallId, for: owner)
            else {
                pending = nil
                return
            }
            pending = await ScanFirstCheck.live(dataSource).firstWaiting([entry], in: .app)
        }
    }
}
