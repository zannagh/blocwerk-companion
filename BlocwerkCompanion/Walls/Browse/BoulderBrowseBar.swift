import SwiftUI

/// The heading above a card page or a narrowed list: the level's icon and name. There is no back button: the
/// left-edge swipe (or VoiceOver's escape) goes up a level.
struct BoulderBrowseBar: View {
    let browse: BoulderBrowse

    var body: some View {
        if browse.up != nil {
            HStack(spacing: BWSpace.s) {
                BrowseIconImage(name: browse.icon, size: 18).foregroundStyle(.bwAccent)
                Text(browse.title)
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
    }
}
