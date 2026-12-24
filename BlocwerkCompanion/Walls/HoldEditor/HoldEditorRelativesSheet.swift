import SwiftUI

/// The relatives of the active tool: "Add" and "Remove", or what "Shape" does with the picked hold.
struct HoldEditorRelativesSheet: View {
    let session: HoldEditorSession

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                if session.tool == .shape {
                    let hold = session.model.selected.flatMap { $0.isNew || session.model.hasChanges ? nil : $0 }
                    row(HoldToolsText.splitLabel, "scissors") { hold.map { session.tools?.startSplit($0.id) } }
                        .disabled(hold == nil || session.tools == nil)
                    row(HoldToolsText.mergeLabel, "circle.circle") { hold.map { session.tools?.startMerge($0.id) } }
                        .disabled(hold == nil || session.tools == nil)
                    if hold == nil {
                        Text(session.model.hasChanges ? HoldToolsText.saveFirst : "Pick a saved hold first.")
                            .bwFont(.small).foregroundStyle(.bwTextSecondary)
                    }
                } else {
                    ForEach([HoldEditorTool.add, .remove], id: \.self) { tool in
                        row(tool.title, tool.symbol) { session.choose(tool) }
                            .accessibilityAddTraits(tool == session.tool ? .isSelected : [])
                    }
                }
            }
            .padding(BWSpace.xxl)
        }
        .presentationDetents([.medium])
    }

    private func row(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(title, systemImage: symbol) {
            action()
            dismiss()
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
    }
}
