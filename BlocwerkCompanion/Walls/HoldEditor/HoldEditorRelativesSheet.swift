import SwiftUI

/// The relatives of the active tool, as "Remove" of "Add", or what else "Shape" does with the picked hold.
struct HoldEditorRelativesSheet: View {
    let session: HoldEditorSession

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                if session.tool == .shape {
                    outline
                    otherTools
                } else {
                    ForEach(session.tool.relatives, id: \.self) { tool in
                        row(tool.title, tool.symbol) { session.choose(tool) }
                            .accessibilityAddTraits(tool == session.tool ? .isSelected : [])
                    }
                }
            }
            .padding(BWSpace.xxl)
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    private var outline: some View {
        if session.isShaping, let hold = session.model.selected {
            title("This outline")
            row(hold.outline.isSmooth ? "Back to corners" : "Smooth it", "scribble.variable") { session.toggleSmooth() }
                .disabled(!hold.outline.hasOutline)
            row("Back to a circle", "circle") { session.backToCircle() }
                .disabled(!hold.outline.hasOutline)
            title("Other tools")
        }
    }

    @ViewBuilder
    private var otherTools: some View {
        let selected = session.model.selected
        // The instance refuses to cut or join a virtual hold.
        let isVirtual = selected?.isVirtual == true
        let hold = selected.flatMap { $0.isNew || $0.isVirtual || session.model.hasChanges ? nil : $0 }
        row(HoldToolsText.splitLabel, "scissors") { hold.map { hold in session.beginJoinOrCut { $0.startSplit(hold.id) } } }
            .disabled(hold == nil || session.tools == nil)
        row(HoldToolsText.mergeLabel, "circle.circle") { hold.map { hold in session.beginJoinOrCut { $0.startMerge(hold.id) } } }
            .disabled(hold == nil || session.tools == nil)
        if session.tools == nil {
            note("Cutting and joining need your instance.")
        } else if isVirtual {
            note("A virtual hold cannot be cut or joined here.")
        } else if hold == nil {
            note(session.model.hasChanges ? HoldToolsText.saveFirst : "Pick a saved hold first.")
        }
    }

    private func title(_ text: String) -> some View {
        Text(text).bwFont(.secondary).foregroundStyle(.bwTextHeading).accessibilityAddTraits(.isHeader)
    }

    private func note(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }

    private func row(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(title, systemImage: symbol) {
            action()
            dismiss()
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
    }
}
