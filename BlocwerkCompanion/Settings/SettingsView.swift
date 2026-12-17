import SwiftUI

struct SettingsView: View {
    var body: some View {
        BWPage {
            BWBackTitle(title: "Settings")
            InstancesCard()
            BWCard(title: "Account") {
                SignInSection()
            }
            SafetyCard()
            AppearanceCard()
            FaceIDCard()
            AboutSection()
            OfflineStorageCard()
            DeveloperSection()
        }
        .bwTopBar()
        .defaultScrollAnchor(DebugLaunch.scrollsToBottom ? .bottom : nil)
    }
}
