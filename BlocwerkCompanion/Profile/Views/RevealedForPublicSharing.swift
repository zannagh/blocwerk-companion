import SwiftUI

/// Marks the public walls card: asked for, the page scrolls to it once it is there.
struct RevealedForPublicSharing: ViewModifier {
    @Environment(ProfileNavigator.self) private var navigator
    @Environment(\.revealPublicSharing) private var reveal

    func body(content: Content) -> some View {
        content
            .id(ProfileNavigator.publicSharingAnchor)
            .onChange(of: navigator.showsPublicSharing, initial: true) { _, wanted in
                if wanted {
                    // After this update, so the card has its place on the page.
                    Task { @MainActor in
                        reveal?()
                        navigator.showsPublicSharing = false
                    }
                }
            }
    }
}

extension View {
    func revealedForPublicSharing() -> some View {
        modifier(RevealedForPublicSharing())
    }
}
