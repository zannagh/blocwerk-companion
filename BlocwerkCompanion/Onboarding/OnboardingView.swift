import SwiftUI

struct OnboardingView: View {
    @Environment(AppSettings.self) private var settings
    @State private var address = InstanceURL.defaultText

    private var isValid: Bool {
        InstanceURL.parse(address) != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                InstanceAddressSection(address: $address)
                SignInSection()
                Section {
                    Button("Continue") {
                        settings.setInstance(address)
                    }
                    .disabled(!isValid)
                }
            }
            .navigationTitle("Blocwerk instance")
        }
    }
}
