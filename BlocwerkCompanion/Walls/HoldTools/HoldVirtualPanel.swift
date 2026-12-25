import SwiftUI

/// The questions about a virtual hold, over the photo: make it real, or join it with another one.
struct HoldVirtualPanel: View {
    let tools: HoldToolsModel
    /// The photo's holds and their boulders, which the sentences name.
    let editor: HoldEditorModel
    let changed: () async -> Void

    var body: some View {
        switch tools.step {
        case .makingReal(let virtual, let picked):
            makeReal(virtual, on: picked)
        case .pickingVirtual:
            HStack {
                text([HoldToolsText.pickVirtual])
                Spacer()
                cancel.buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        case .joiningVirtual(_, let second):
            question(HoldToolsText.joinVirtual(hold(second)?.copyBoulders(in: editor.uses)), "Join") {
                await tools.joinVirtual()
            }
        default:
            EmptyView()
        }
    }

    private func makeReal(_ virtual: UUID, on picked: UUID?) -> some View {
        let kept = hold(virtual)?.boulders(in: editor.uses)
        let other = picked.flatMap(hold)
        let lines = other.map { HoldToolsText.makeOne($0.name, kept: kept, moved: $0.copyBoulders(in: editor.uses)) }
        let title = other == nil ? HoldToolsText.makeRealLabel : HoldToolsText.makeOneLabel
        return question(lines ?? HoldToolsText.makeReal(kept), title) {
            await tools.makeReal()
        }
    }

    private func question(_ lines: [String], _ title: String, confirm: @escaping () async -> Bool) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            text(lines)
            HStack {
                cancel.buttonStyle(BWSecondaryButtonStyle())
                Button(title) { Task { if await confirm() { await changed() } } }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            }
        }
    }

    private var cancel: some View {
        Button("Cancel") { tools.cancel() }
    }

    private func text(_ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            ForEach(lines, id: \.self) { Text($0) }
        }
        .bwFont(.small)
        .foregroundStyle(.bwText)
    }

    private func hold(_ id: UUID) -> EditedHold? {
        editor.holds.first { $0.id == id }
    }
}
