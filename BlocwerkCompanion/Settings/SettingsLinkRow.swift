import SwiftUI

struct SettingsLinkRow: View {
    let title: String

    var body: some View {
        HStack {
            Text(title)
                .bwFont(.body)
                .foregroundStyle(.bwText)
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(.bwTextSecondary)
        }
        .frame(minHeight: 32)
        .contentShape(.rect)
    }
}
