import SwiftUI

/// The instance's words about what is used and what is not, as they come.
struct TrainingWallFactsView: View {
    let facts: TrainingWallFacts

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            list(facts.used)
            list(facts.notUsed)
            Text(facts.note)
        }
        .bwFont(.small)
        .foregroundStyle(.bwTextSecondary)
    }

    private func list(_ list: TrainingWallFactList) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(list.heading).bwFont(.itemName).foregroundStyle(.bwTextHeading).accessibilityAddTraits(.isHeader)
            ForEach(list.items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: BWSpace.s) {
                    Text("•").accessibilityHidden(true)
                    Text(item)
                }
            }
        }
    }
}
