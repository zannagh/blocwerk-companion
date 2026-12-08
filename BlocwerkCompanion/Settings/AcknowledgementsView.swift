import SwiftUI

struct AcknowledgementsView: View {
    var body: some View {
        BWPage {
            BWBackTitle(title: "Fonts")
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
        .systemSwipeBack()
    }
}
