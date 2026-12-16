import SwiftUI

/// On a wall's page: the wall was made with "Create Wall and scan" and its scan has not been uploaded yet.
struct ScanFirstWallBanner: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(\.showWallRoutes) private var showWallRoutes
    @State private var pending: ScanFirstPending?

    var body: some View {
        Group {
            if let pending {
                ScanFirstResumeCard(
                    pending: pending, setAsideTitle: "Set the scan aside",
                    onContinue: { showWallRoutes([.wall(wallId), .scanFirst(wallId)]) },
                    onSetAside: {
                        ScanFirstMemory().clear(wallId)
                        self.pending = nil
                    })
            }
        }
        .onAppear {
            pending = ScanFirstMemory().load(for: instances.active).flatMap { $0.wallId == wallId ? $0 : nil }
        }
    }
}
