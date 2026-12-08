import SwiftUI

/// The picked hold's two tools, as the web's toolbar names them; a panel with unsaved changes saves or discards first.
struct HoldToolButtons: View {
    let hold: EditedHold
    let model: HoldEditorModel
    let tools: HoldToolsModel

    var body: some View {
        if model.hasChanges {
            Text(HoldToolsText.saveFirst).bwFont(.small).foregroundStyle(.bwTextSecondary)
        } else {
            HStack(spacing: BWSpace.m) {
                Button(HoldToolsText.mergeLabel, systemImage: "circle.circle") { tools.startMerge(hold.id) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                Button(HoldToolsText.splitLabel, systemImage: "scissors") { tools.startSplit(hold.id) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }
}
