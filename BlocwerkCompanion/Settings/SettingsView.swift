import SwiftUI

struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @State private var address = ""
    @State private var toast: String?

    private var canSave: Bool {
        guard let url = InstanceURL.parse(address) else {
            return false
        }
        return url != settings.instanceURL
    }

    var body: some View {
        BWPage {
            BWBackTitle(title: "Settings")
            BWCard(title: "Blocwerk instance") {
                InstanceAddressSection(address: $address)
                Button("Save address", action: save)
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                    .disabled(!canSave)
            }
            BWCard(title: "Account") {
                SignInSection()
            }
            AppearanceCard()
            AboutSection()
            DeveloperSection()
        }
        .bwTopBar()
        .bwToast($toast)
        .onAppear {
            address = settings.instanceURL?.absoluteString ?? InstanceURL.defaultText
        }
    }

    private func save() {
        settings.setInstance(address)
        address = settings.instanceURL?.absoluteString ?? address
        toast = "Address saved"
    }
}
