import SwiftUI

/// The boulders that use the hold, by name, under "More". Nothing when none does, or when that is not known.
struct HoldBouldersRow: View {
    let boulders: [HoldUse]?

    var body: some View {
        if let list = HoldEditorText.boulderList(boulders) {
            VStack(alignment: .leading, spacing: BWSpace.s) {
                Text("Boulders").bwFont(.secondary).foregroundStyle(.bwText)
                Text(list).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }
}
