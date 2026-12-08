import SwiftUI

/// Below the photo while a merge or split is under way: what to do next, the preview and its confirmation, and Undo for
/// the last one. `changed` reads the panel's holds again after the instance changed them.
struct HoldToolsPanel: View {
    let tools: HoldToolsModel
    let changed: () async -> Void

    @State private var kept: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if let message = tools.message {
                BWNotice(text: message, kind: .info)
            }
            step
            if tools.last != nil, tools.step == .idle {
                Button("Undo") { Task { if await tools.undo() { await changed() } } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .disabled(tools.isBusy)
    }

    @ViewBuilder
    private var step: some View {
        switch tools.step {
        case .idle:
            EmptyView()
        case .pickingSecond:
            prompt(HoldToolsText.pickSecond)
        case .drawing:
            prompt(HoldToolsText.draw)
        case .merge(let first, let second, let preview):
            merge(first: first, second: second, preview)
        case .split(_, _, let preview):
            split(preview)
        }
    }

    private func prompt(_ text: String) -> some View {
        HStack {
            Text(text).bwFont(.small).foregroundStyle(.bwText)
            Spacer()
            Button("Cancel") { tools.cancel() }.buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }

    private func merge(first: UUID, second: UUID, _ preview: HoldMergePreview) -> some View {
        let stays = kept ?? preview.suggestedKeptId
        return VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(HoldToolsText.mergeSummary(preview, first: first, second: second)).bwFont(.small).foregroundStyle(.bwText)
            Picker("The hold that stays", selection: Binding(get: { stays }, set: { kept = $0 })) {
                Text("First hold stays").tag(first)
                Text("Second hold stays").tag(second)
            }
            .pickerStyle(.segmented)
            HStack {
                Button("Cancel") { tools.cancel() }.buttonStyle(BWSecondaryButtonStyle())
                Button("Merge") { Task { if await tools.merge(keeping: stays) { await changed() } } }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            }
        }
    }

    @ViewBuilder
    private func split(_ preview: HoldSplitPreview) -> some View {
        if let refusal = preview.refusal {
            BWNotice(text: refusal, kind: .warning)
            prompt(HoldToolsText.draw)
        } else {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text(preview.boulders.isEmpty ? "No boulder uses this hold." : "Pick the boulders that go with the smaller part (dashed):")
                    .bwFont(.small).foregroundStyle(.bwText)
                ForEach(preview.boulders) { boulder in
                    Toggle(boulder.name + (boulder.isHistoric ? " (historic)" : ""), isOn: Binding(
                        get: { tools.toSmaller.contains(boulder.id) },
                        set: { on in
                            if on { tools.toSmaller.insert(boulder.id) } else { tools.toSmaller.remove(boulder.id) }
                        }))
                    .bwFont(.secondary)
                }
                HStack {
                    Button("Cancel") { tools.cancel() }.buttonStyle(BWSecondaryButtonStyle())
                    Button("Split") { Task { if await tools.split() { await changed() } } }
                        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                }
            }
        }
    }
}
