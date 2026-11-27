import SwiftUI

struct AcknowledgementsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        BWPage {
            HStack(spacing: BWSpace.xs) {
                Button("Back", systemImage: "chevron.left") { dismiss() }
                    .buttonStyle(.bwIcon)
                BWPageTitle("Fonts")
            }
            ForEach(FontLicence.all) { licence in
                BWCard(title: licence.name) {
                    Text(licence.text ?? "The licence file is missing from this build.")
                        .bwFont(.caption)
                        .foregroundStyle(.bwTextSecondary)
                }
            }
        }
        .bwTopBar()
        .toolbarVisibility(.hidden, for: .navigationBar)
    }
}
