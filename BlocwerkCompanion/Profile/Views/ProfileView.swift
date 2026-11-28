import SwiftUI

/// The Profile tab: who you are, the web page's tabs (App, Account, TopLogger), this iPhone's key and Sign out, and
/// the app's settings. Signed out, it shows the sign-in card.
struct ProfileView: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var showsSettings = DebugLaunch.opensSettings
    @State private var section = DebugLaunch.profileSection ?? .app

    var body: some View {
        NavigationStack {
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
            .bwTopBar()
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showsSettings) {
                SettingsView()
                    .toolbarVisibility(.hidden, for: .navigationBar)
            }
        }
    }

    private var service: (any ProfileService)? {
        if DebugLaunch.usesProfileFixtures {
            return FixtureProfileService()
        }
        guard let client = instances.client else {
            return nil
        }
        return APIProfileService(client: client)
    }
}
