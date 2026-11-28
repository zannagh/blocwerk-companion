import SwiftUI

/// One line of the security card: a label and what it is set to.
struct SecurityValueRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: BWSpace.xl) {
            Text(label).bwFont(.body).foregroundStyle(.bwText)
            Spacer(minLength: 0)
            Text(value)
                .bwFont(.body)
                .foregroundStyle(.bwTextSecondary)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}
