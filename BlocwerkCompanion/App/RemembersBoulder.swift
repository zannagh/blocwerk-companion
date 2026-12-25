import SwiftUI

/// A boulder's page tells `LastBoulders` that it is looked at, and whether the boulder is still there.
struct RemembersBoulder: ViewModifier {
    let route: WallRoute
    /// Nil while that is not known: not read yet, or not to be read.
    let isThere: Bool?

    @Environment(TabBarState.self) private var bar: TabBarState?

    func body(content: Content) -> some View {
        content
            // Also when it comes back from under another page or tab.
            .onAppear(perform: tell)
            .onChange(of: isThere) { tell() }
    }

    private func tell() {
        if let isThere {
            bar?.lastBoulders.looked(at: route, isThere: isThere)
        }
    }
}
