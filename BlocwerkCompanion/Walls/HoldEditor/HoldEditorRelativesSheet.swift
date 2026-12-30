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
                    if session.model.offers.joins {
                        otherTools
                    }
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
            if session.model.offers.joins {
                title("Other tools")
            }
        }
    }

    @ViewBuilder
    private var otherTools: some View {
        let model = session.model
        let rows = HoldShapeRows(
            selected: model.selected, holds: model.holds, hasChanges: model.hasChanges, hasTools: session.tools != nil,
            takesVirtual: model.takesDirections && model.offers.products)
        if rows.isForVirtual {
            tool(HoldToolsText.makeRealLabel, "checkmark.circle", on: rows.holdId) { $0.startMakeReal($1) }
            tool(HoldToolsText.joinVirtualLabel, "circle.dashed", on: rows.hasOtherVirtual ? rows.holdId : nil) {
                $0.startVirtualJoin($1)
            }
        } else {
            tool(HoldToolsText.splitLabel, "scissors", on: rows.holdId) { $0.startSplit($1) }
            tool(HoldToolsText.mergeLabel, "circle.circle", on: rows.holdId) { $0.startMerge($1) }
        }
        rows.note.map(note)
    }

    /// A row that begins a tool with the picked hold; disabled without one.
    private func tool(
        _ title: String, _ symbol: String, on holdId: UUID?, start: @escaping (HoldToolsModel, UUID) -> Void
    ) -> some View {
        row(title, symbol) { holdId.map { id in session.beginJoinOrCut { start($0, id) } } }
            .disabled(holdId == nil)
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
