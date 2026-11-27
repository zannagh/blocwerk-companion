import SwiftUI

struct InstanceAddressSection: View {
    @Binding var address: String

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            BWInputField(title: "URL", text: $address)
                .keyboardType(.URL)
                .textContentType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if InstanceURL.parse(address) == nil {
                BWNotice(
                    text: "Enter an HTTPS address, for example \(InstanceURL.defaultText).",
                    kind: .danger)
            } else {
                Text("The address of the Blocwerk web app you climb with.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }
}
