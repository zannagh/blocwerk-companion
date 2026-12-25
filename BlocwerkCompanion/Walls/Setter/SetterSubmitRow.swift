import SwiftUI

/// Save as Draft and Publish (create), or Save Revision / Save Draft (revise), with the web's hints.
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
                if model.isRevise, let unseen = model.unseenPicks {
                    // As the web: a pick on a panel never shown is looked at before the revision saves.
                    Button("Check \(unseen.count) selected on \(model.label(of: unseen.panel)) first") {
                        model.show(unseen.panel)
                    }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                } else {
                    Button(primaryTitle) { save(model.isRevise && model.isEditingDraft) }
                        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                        .disabled(!model.canPublish)
                }
            }
            if let missing = model.missing {
                Text(missing)
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            if !model.isRevise {
                Text("A draft is visible to the wall's members and any setter can edit it, but it can't be attempted or flashed until you publish it.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            Text("Saved on this device first: it is sent when the instance can be reached.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }

    private var primaryTitle: String {
        let others = model.picksOnOtherPanels
        let holds = "\(model.picks.count) holds" + (others > 0 ? ", \(others) on other panels" : "")
        if model.isRevise {
            return model.isEditingDraft ? "Save Draft (\(holds))" : "Save Revision (\(holds))"
        }
        return "Publish (\(holds))"
    }
}
