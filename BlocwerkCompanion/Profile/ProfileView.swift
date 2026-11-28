import SwiftUI

/// The Profile tab: the account this iPhone is signed in as (or the sign-in screen), the web
/// page's parts, and the app's settings.
struct ProfileView: View {
    @Environment(AuthStore.self) private var auth
    @State private var showsSettings = DebugLaunch.opensSettings

    var body: some View {
        NavigationStack {
            BWPage {
                BWPageTitle("Profile")
                if case .signedIn(let account) = auth.state {
                    AccountCard(account: account)
                    WebPageCard(
                        path: AppTab.profile.webPath,
                        message: "Your stats, history and preferences are on the web for now.")
                } else {
                    SignInCard()
                }
                BWCard(title: "This iPhone") {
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
}
