import SwiftUI

/// The gym's word on what a boulder is like, under its heading.
struct GymSaysChips: View {
    let tags: [SectionTag]

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("The gym says")
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityAddTraits(.isHeader)
            FlowRow(spacing: BWSpace.m) {
                ForEach(tags) { tag in
                    StyleChipFace(text: tag.name, icon: tag.icon, look: .filled)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(tag.name)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
