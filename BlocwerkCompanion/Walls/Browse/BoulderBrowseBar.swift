import SwiftUI

/// The heading above a card page or a narrowed list, as the web's `BrowseBar`: the way one level back up
/// ("← Boulders", "← Styles", "← Hold types"), then the level's icon and name. The left-edge swipe (or VoiceOver's
/// escape) goes up a level too.
struct BoulderBrowseBar: View {
    let browse: BoulderBrowse
    let goUp: () -> Void

    var body: some View {
        if browse.up != nil {
            HStack(spacing: BWSpace.l) {
                Button(action: goUp) {
                    Label(browse.upLabel, systemImage: "arrow.left")
                        .bwFont(.button)
                        .foregroundStyle(.bwAccent)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back to \(browse.upLabel)")
                HStack(spacing: BWSpace.s) {
                    BrowseIconImage(name: browse.icon, size: 18).foregroundStyle(.bwAccent)
                    Text(browse.title)
                        .bwFont(.sectionTitle)
                        .foregroundStyle(.bwTextHeading)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
            }
        }
    }
}
