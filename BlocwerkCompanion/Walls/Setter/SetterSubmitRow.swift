import SwiftUI

/// Save as Draft and Publish (create), or Save (revise), with the web's hints.
struct SetterSubmitRow: View {
    let model: BoulderEditorModel
    let save: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            HStack(spacing: BWSpace.l) {
                if !model.isRevise {
                    Button("Save as Draft") { save(true) }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                        .disabled(!model.canSaveDraft)
                }
                Button(model.isRevise ? "Save (\(model.picks.count) holds)" : "Publish (\(model.picks.count) holds)") {
                    save(model.isRevise && model.isEditingDraft)
                }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(!model.canPublish)
            }
            if !model.isRevise {
                Text("A draft is visible to the wall's members and any setter can edit it, but it can't be attempted or flashed until you publish it.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            Text("Saved on this iPhone first: it is sent when the instance can be reached.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }
}
