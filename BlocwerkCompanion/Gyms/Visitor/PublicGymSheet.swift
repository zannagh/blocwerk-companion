import SwiftUI

/// The Walls tab's sheet for a visitor's gym, opened from the list or by a link. It cannot be up beside the public
/// wall's, so that one closes first.
struct PublicGymSheet: ViewModifier {
    @Binding var wall: PublicWall?
    /// Counts the closed wall sheets.
    let wallsClosed: Int

    @State private var shown: PublicGymVisit?
    @State private var waiting: PublicGymVisit?
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(WallNavigator.self) private var navigator

    func body(content: Content) -> some View {
        content
            .environment(\.openPublicGym) { show($0) }
            .sheet(item: $shown) { visit in
                if let api = VisitorGymAPI.current(instances.active) {
                    PublicGymBrowser(visit: visit, api: api)
                }
            }
            .onChange(of: navigator.publicGym) { takeRequested() }
            .onAppear { takeRequested() }
            .onChange(of: wallsClosed) {
                if let visit = waiting {
                    (waiting, shown) = (nil, visit)
                }
            }
            .onChange(of: instances.active) { (waiting, shown) = (nil, nil) }
            .onChange(of: auth.state.isSignedIn) { _, isSignedIn in
                if isSignedIn {
                    (waiting, shown) = (nil, nil)
                }
            }
    }

    private func takeRequested() {
        if let visit = navigator.publicGym {
            navigator.publicGym = nil
            // The tab is being shown for this link: the sheet opens once it is on screen.
            Task { @MainActor in show(visit) }
        }
    }

    private func show(_ visit: PublicGymVisit) {
        if wall == nil {
            shown = visit
        } else {
            (waiting, wall) = (visit, nil)
        }
    }
}
