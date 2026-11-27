import SwiftUI

/// The Profile tab: the web page's parts stay on the web for now; the app's settings live here.
struct ProfileView: View {
    @State private var showsSettings = DebugLaunch.opensSettings

    var body: some View {
        NavigationStack {
            BWPage {
                BWPageTitle("Profile")
                WebPageCard(
                    path: AppTab.profile.webPath,
                    message: "Your stats, history and preferences are on the web for now.")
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
