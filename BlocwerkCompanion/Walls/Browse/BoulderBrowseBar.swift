import SwiftUI

/// The bar above a card page or a narrowed list: back one level, and what is shown.
struct BoulderBrowseBar: View {
    @Binding var browse: BoulderBrowse

    var body: some View {
        if let up = browse.up {
            HStack(spacing: BWSpace.m) {
                Button(up.title, systemImage: "chevron.left") {
                    withAnimation(.easeOut(duration: 0.15)) { browse = up }
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                HStack(spacing: BWSpace.s) {
                    BrowseIconImage(name: browse.icon, size: 18).foregroundStyle(.bwAccent)
                    Text(browse.title)
                        .bwFont(.button)
                        .foregroundStyle(.bwTextHeading)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
            }
        }
    }
}
