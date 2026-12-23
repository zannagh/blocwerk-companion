import SwiftUI

/// A settings panel: an optional section title above its content.
struct BWCard<Content: View>: View {
    var title: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            if let title {
                Text(title)
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    // Any larger and a long word ("magnification") breaks in the middle on a small iPhone.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility4)
                    .accessibilityAddTraits(.isHeader)
            }
            content
        }
        .bwCard()
    }
}
