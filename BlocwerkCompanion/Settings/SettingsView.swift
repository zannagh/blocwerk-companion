import SwiftUI

struct SettingsView: View {
    var body: some View {
        BWPage {
            BWBackTitle(title: "Settings")
            InstancesCard()
            BWCard(title: "Account") {
                SignInSection()
            }
            AppearanceCard()
            FaceIDCard()
            AboutSection()
            DeveloperSection()
        }
        .bwTopBar()
    }
}
