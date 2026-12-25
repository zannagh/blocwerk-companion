import SwiftUI

struct SettingsView: View {
    var body: some View {
        BWPage {
            BWBackTitle(title: "Settings")
            InstancesCard()
            BWCard(title: "Account") {
                SignInSection()
            }
            OfflineStorageCard()
            SafetyCard()
            AppearanceCard()
            FaceIDCard()
            AboutSection()
            DeveloperSection()
        }
        .bwTopBar()
        .defaultScrollAnchor(DebugLaunch.scrollsToBottom ? .bottom : nil)
    }
}
