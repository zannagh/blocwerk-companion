import SwiftUI

/// The web revise's "N selected on other panels:" with a button per panel ("2 on Panel 2/3 →"): picks are per hold
/// across every panel, but the picker draws one, so it says so, with a way there.
struct ReviseOffPanelRow: View {
    let model: BoulderEditorModel

    var body: some View {
        let others = model.picksByOtherPanel
        if !others.isEmpty {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("\(others.reduce(0) { $0 + $1.count }) selected on other panels:")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                FlowRow(spacing: BWSpace.m) {
                    ForEach(others, id: \.panel) { entry in
                        Button("\(entry.count) on \(model.label(of: entry.panel)) →") { model.show(entry.panel) }
                            .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    }
                }
            }
        }
    }
}
