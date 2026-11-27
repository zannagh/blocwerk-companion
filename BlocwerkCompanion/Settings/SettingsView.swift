import SwiftUI

struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @State private var address = ""

    private var canSave: Bool {
        guard let url = InstanceURL.parse(address) else {
            return false
        }
        return url != settings.instanceURL
    }

    var body: some View {
        NavigationStack {
            Form {
                InstanceAddressSection(address: $address)
                Section {
                    Button("Save address") {
                        settings.setInstance(address)
                        address = settings.instanceURL?.absoluteString ?? address
                    }
                    .disabled(!canSave)
                }
                SignInSection()
                Section("Data") {
                    NavigationLink("Captures") {
                        PackageListView()
                    }
                }
                AboutSection()
            }
            .navigationTitle("Settings")
            .onAppear {
                address = settings.instanceURL?.absoluteString ?? InstanceURL.defaultText
            }
        }
    }
}
