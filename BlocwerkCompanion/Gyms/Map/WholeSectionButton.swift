import SwiftUI

/// Leads a section's map that was zoomed or moved back to the whole section.
struct WholeSectionButton: View {
    let model: SectionMapModel

    var body: some View {
        Button {
            model.showWhole()
        } label: {
            Text("Whole section")
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .padding(.horizontal, BWSpace.xl)
                .frame(minHeight: 44)
                .background(.bwMapFloor, in: .rect(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.bwBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .padding(6)
    }
}
