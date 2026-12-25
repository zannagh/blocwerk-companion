import SwiftUI

/// "← All walls" or "← All gyms" above the page Browse leads to during a session, as Browse itself no longer goes to that
/// list then. Nothing on another wall or gym, or without a session.
struct SessionBackLink: View {
    let place: SessionPlace

    @Environment(TabBarState.self) private var bar: TabBarState?
    @Environment(\.goToWalls) private var goToWalls
    @Environment(\.openGyms) private var openGyms

    var body: some View {
        if SessionPlace(bar?.session) == place, let action {
            Button(action: action) {
                Label(title, systemImage: "arrow.left")
                    .bwFont(.button)
                    .foregroundStyle(.bwAccent)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private var title: String {
        switch place {
        case .wall: "All walls"
        case .gym: "All gyms"
        }
    }

    private var action: (() -> Void)? {
        switch place {
        case .wall: goToWalls
        case .gym: openGyms
        }
    }
}
