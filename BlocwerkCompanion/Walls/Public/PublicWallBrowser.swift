import SwiftUI

/// The sheet belongs to the tab, so a demo finishing its load cannot replace an open public wall.
/// A separate stack keeps every boulder on this reader even if the account also owns this wall.
struct PublicWallBrowser: View {
    let source: PublicWallDataSource
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openSignIn) private var openSignIn
    @State private var live = WallLiveCenter()
    @State private var queue = MarkQueue(writer: UnsentMarkWriter(), file: nil)

    var body: some View {
        NavigationStack {
            WallView(wallId: source.wallId)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    PublicWallFooter(wallId: source.wallId)
                }
                .navigationDestination(for: WallRoute.self) { route in
                    if Self.allows(route, on: source.wallId) {
                        WallRouteScreen(route: route)
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
        .modifier(WallSourceEnvironment(source: source, readerId: nil))
        .environment(live)
        .environment(queue)
        .environment(\.goToWalls) { dismiss() }
        .environment(\.showWallList) { dismiss() }
        .environment(\.openSignIn, signIn)
    }

    /// The sign-in is behind the sheet, which therefore closes first.
    private var signIn: (() -> Void)? {
        openSignIn.map { open in
            {
                dismiss()
                open()
            }
        }
    }

    /// Keep links to member profiles, editors and administration out of the visitor stack.
    nonisolated static func allows(_ route: WallRoute, on wallId: UUID) -> Bool {
        switch route {
        case .wall(let id), .wallPage(let id, _), .boulder(let id, _), .view3D(let id, _), .holdInventory(let id):
            id == wallId
        default:
            false
        }
    }
}
