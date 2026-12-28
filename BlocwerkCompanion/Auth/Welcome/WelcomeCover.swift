import SwiftUI

extension EnvironmentValues {
    /// The keys are read: before that a signed-in reader still looks signed out.
    @Entry var startupDone = false
}

/// Shows the welcome once on a fresh install, over the tabs, until a button is pressed. Debug builds show it only with
/// `-bwWelcome show`, so that the screens the launch arguments open are not covered.
struct WelcomeCover: ViewModifier {
    /// Opens the sign-in on its tab.
    let openSignIn: () -> Void

    @AppStorage("welcomeSeen") private var seen = false
    @Environment(\.startupDone) private var startupDone
    @Environment(AuthStore.self) private var auth

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: Binding(get: { isShown }, set: { if !$0 { seen = true } })) {
            WelcomeView(
                signIn: {
                    auth.prepareSignIn()
                    finish(openingSignIn: true)
                },
                signInWithApple: {
                    finish(openingSignIn: true)
                    Task { await auth.signInWithApple() }
                },
                lookAround: { finish(openingSignIn: false) })
        }
    }

    private var isShown: Bool {
        !seen && startupDone && auth.state == .signedOut && DebugLaunch.showsWelcome
    }

    private func finish(openingSignIn: Bool) {
        seen = true
        if openingSignIn {
            openSignIn()
        }
    }
}

extension View {
    func welcomeCover(openSignIn: @escaping () -> Void) -> some View {
        modifier(WelcomeCover(openSignIn: openSignIn))
    }
}
