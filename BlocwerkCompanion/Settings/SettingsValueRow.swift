import SwiftUI

struct SettingsValueRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .bwFont(.body)
                .foregroundStyle(.bwText)
            Spacer()
            Text(value)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
        }
        .accessibilityElement(children: .combine)
    }
}
