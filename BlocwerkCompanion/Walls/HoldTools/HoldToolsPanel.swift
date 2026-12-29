import SwiftUI

/// Over the photo while a merge or split is under way: what to do next, the preview and its confirmation, and Undo for
/// the last one. `changed` reads the panel's holds again after the instance changed them.
struct HoldToolsPanel: View {
    let tools: HoldToolsModel
    /// Undo reads the panel again, which would drop them: it waits until they are saved or discarded.
    let hasUnsavedChanges: Bool
    let editor: HoldEditorModel
    let changed: () async -> Void

    @State private var kept: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if tools.step == .idle {
                HStack(alignment: .top, spacing: BWSpace.m) {
                    if let message = tools.message {
                        BWNotice(text: message, kind: .info)
                    }
                    Spacer(minLength: 0)
                    Button { tools.putAway() } label: {
                        Image(systemName: "xmark").frame(minWidth: 44, minHeight: 44).contentShape(.rect)
                    }
                    .foregroundStyle(.bwTextSecondary)
                    .accessibilityLabel("Close this message")
                }
            } else if let message = tools.message {
                BWNotice(text: message, kind: .info)
            }
            step
            if tools.last != nil, tools.step == .idle {
                Button(HoldToolsText.undoLabel) { Task { if await tools.undo() { await changed() } } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(hasUnsavedChanges)
                if hasUnsavedChanges {
                    Text(HoldToolsText.saveFirst).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
        }
        .disabled(tools.isBusy)
        // A new pair is a new question: the hold that stays starts at the preview's suggestion again.
        .onChange(of: tools.step) { kept = nil }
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
        case .makingReal, .pickingVirtual, .joiningVirtual:
            HoldVirtualPanel(tools: tools, editor: editor, changed: changed)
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
            Text(HoldToolsText.mergeSummary(preview, first: first, second: second, boulders: tools.source.hasBoulders)).bwFont(.small).foregroundStyle(.bwText)
            Picker("The hold that stays", selection: Binding(get: { stays }, set: { kept = $0 })) {
                Text("First hold stays").tag(first)
                Text("Second hold stays").tag(second)
            }
            .pickerStyle(.segmented)
            HStack {
                Button("Cancel") { tools.cancel() }.buttonStyle(BWSecondaryButtonStyle())
                Button("Join") { Task { if await tools.merge(keeping: stays) { await changed() } } }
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
                if tools.source.hasBoulders {
                    Text(preview.boulders.isEmpty ? "No boulder uses this hold." : "Pick the boulders that go with the smaller part (dashed):")
                        .bwFont(.small).foregroundStyle(.bwText)
                }
                ForEach(preview.boulders) { boulder in
                    Toggle(boulder.name + (boulder.isHistoric ? " (historic)" : ""), isOn: Binding(
                        get: { tools.toSmaller.contains(boulder.id) },
                        set: { on in
                            if on { tools.toSmaller.insert(boulder.id) } else { tools.toSmaller.remove(boulder.id) }
                        }))
                    .bwFont(.secondary)
                }
                if preview.panelLinks > 0 {
                    links(preview)
                }
                HStack {
                    Button("Cancel") { tools.cancel() }.buttonStyle(BWSecondaryButtonStyle())
                    Button("Cut") { Task { if await tools.split() { await changed() } } }
                        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                }
            }
        }
    }

    /// Until one is picked it shows what the server would do, which follows the ticks.
    private func links(_ preview: HoldSplitPreview) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(HoldToolsText.linkQuestion(preview.panelLinks)).bwFont(.small).foregroundStyle(.bwText)
            Picker("The part that is linked", selection: Binding(
                get: { tools.linksToSmaller ?? tools.serverLinksToSmaller(preview) }, set: { tools.linksToSmaller = $0 })) {
                Text("Larger part").tag(false)
                Text("Smaller part").tag(true)
            }
            .pickerStyle(.segmented)
        }
    }
}
