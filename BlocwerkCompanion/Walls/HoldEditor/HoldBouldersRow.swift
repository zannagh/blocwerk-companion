import SwiftUI

/// The boulders that use the hold, under "More", as the web lists them: grade, start or top, draft and historic. A tap
/// opens the boulder while nothing is unsaved. Nothing when none does, or when that is not known.
struct HoldBouldersRow: View {
    let boulders: [HoldUse]?

    @Environment(\.openBoulder) private var open

    var body: some View {
        if let boulders, !boulders.isEmpty {
            LazyVStack(alignment: .leading, spacing: BWSpace.xs) {
                Text("Boulders").bwFont(.secondary).foregroundStyle(.bwText).accessibilityAddTraits(.isHeader)
                ForEach(Array(boulders.enumerated()), id: \.offset) { _, use in
                    row(use)
                }
                if open == nil {
                    Text("Save or discard your changes to open one.").bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func row(_ use: HoldUse) -> some View {
        if use.opensBoulder(open != nil), let id = use.id, let open {
            Button { open(id) } label: { HoldBoulderLine(use: use, opens: true) }
                .buttonStyle(.bwRow)
                .accessibilityLabel(HoldEditorText.boulderSpoken(use))
        } else {
            HoldBoulderLine(use: use, opens: false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(HoldEditorText.boulderSpoken(use))
        }
    }
}
