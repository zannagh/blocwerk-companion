import SwiftUI

struct InstanceAddressSection: View {
    @Binding var address: String

    var body: some View {
        Section {
            TextField("URL", text: $address)
                .keyboardType(.URL)
                .textContentType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        } header: {
            Text("URL")
        } footer: {
            if InstanceURL.parse(address) == nil {
                Text("Enter an HTTPS address, for example \(InstanceURL.defaultText).")
                    .foregroundStyle(.red)
            } else {
                Text("The address of the Blocwerk web app you climb with.")
            }
        }
    }
}
