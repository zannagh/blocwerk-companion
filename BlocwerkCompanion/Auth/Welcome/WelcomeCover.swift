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
        content
            // Whoever is signed in has been through it: signing out later does not bring it back.
            .onChange(of: auth.state.isSignedIn, initial: true) { _, signedIn in
                if signedIn {
                    seen = true
                }
            }
            .fullScreenCover(isPresented: Binding(get: { isShown }, set: { if !$0 { seen = true } })) {
                WelcomeView(
                    createAccount: {
                        auth.prepareSignIn(signup: true)
                        finish(openingSignIn: true)
                    },
                    signIn: {
                        auth.prepareSignIn()
                        finish(openingSignIn: true)
                    },
                    signInWithApple: {
                        finish(openingSignIn: true)
                        Task { await continueWithApple() }
                    },
                    lookAround: { finish(openingSignIn: false) })
            }
    }

    /// An Apple ID no account is linked to goes on to the sign-up, as the web page offers one.
    private func continueWithApple() async {
        if case .notLinked = await auth.signInWithApple() {
            auth.notice = nil
            auth.prepareSignIn(signup: true)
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
