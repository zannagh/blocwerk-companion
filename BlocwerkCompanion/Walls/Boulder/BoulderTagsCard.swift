import SwiftUI

/// The style tags and hold types the setter gave the boulder, as chips.
struct BoulderTagsCard: View {
    let boulder: BouldersDocumentBoulder

    var body: some View {
        let styles = boulder.styles ?? []
        let types = boulder.holdTypes ?? boulder.holdType.map { [$0] } ?? []
        if !styles.isEmpty {
            section("Styles", styles)
        }
        if !types.isEmpty {
            section("Hold types", types)
        }
    }

    private func section(_ title: String, _ names: [String]) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(title).bwFont(.overline).foregroundStyle(.bwTextSecondary)
            FlowRow(spacing: BWSpace.m) {
                ForEach(names, id: \.self) { BWChip(text: $0) }
            }
        }
    }
}
