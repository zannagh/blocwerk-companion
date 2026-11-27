import SwiftUI

struct OnboardingView: View {
    @Environment(AppSettings.self) private var settings
    @State private var address = InstanceURL.defaultText

    private var isValid: Bool {
        InstanceURL.parse(address) != nil
    }

    var body: some View {
        BWPage {
            BWBrandMark()
                .frame(maxWidth: .infinity)
            BWPageTitle("Welcome")
            BWCard(title: "Blocwerk instance") {
                InstanceAddressSection(address: $address)
                Button("Continue") {
                    settings.setInstance(address)
                }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(!isValid)
            }
            BWCard(title: "Account") {
                SignInSection()
            }
        }
        .bwTopBar()
    }
}
