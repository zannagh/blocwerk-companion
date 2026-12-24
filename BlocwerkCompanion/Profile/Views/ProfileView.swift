import SwiftUI

/// The Profile tab: who you are, the web page's tabs (App, Account, TopLogger), this iPhone's key and Sign out, and
/// the app's settings. Signed out, it shows the sign-in card.
struct ProfileView: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var showsSettings = DebugLaunch.opensSettings
    @State private var section = DebugLaunch.profileSection ?? .app
    @Environment(TabResets.self) private var resets
    @Environment(ProfileNavigator.self) private var navigator

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                BWPage {
                    BWPageTitle("Profile")
                    if case .signedIn(let account) = auth.state {
                        ProfileSignedIn(account: account, section: $section, service: service)
                    } else {
                        SignInCard()
                    }
                    BWCard(title: "App") {
                        Button { showsSettings = true } label: {
                            SettingsLinkRow(title: "App settings")
                        }
                    }
                }
                .environment(\.revealPublicSharing) { proxy.scrollTo(ProfileNavigator.publicSharingAnchor, anchor: .top) }
            }
            .bwTopBar()
            .defaultScrollAnchor(DebugLaunch.scrollsToBottom ? .bottom : nil)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .systemSwipeBack()
            .navigationDestination(isPresented: $showsSettings) {
                SettingsView()
                    .toolbarVisibility(.hidden, for: .navigationBar)
                    .systemSwipeBack()
            }
        }
        .onChange(of: resets.count(.profile)) { showsSettings = false }
        .onChange(of: navigator.showsPublicSharing, initial: true) { _, wanted in
            if wanted {
                showsSettings = false
            }
        }
    }

    private var service: (any ProfileService)? {
        ProfileServices.current(instances: instances)
    }
}
