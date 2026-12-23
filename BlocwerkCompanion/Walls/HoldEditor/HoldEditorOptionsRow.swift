import SwiftUI

/// The active tool's options, in one row of fixed height so the photo does not jump between tools.
struct HoldEditorOptionsRow: View {
    @Bindable var session: HoldEditorSession

    private var model: HoldEditorModel {
        session.model
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: BWSpace.l) {
                Text(session.tool == .colour ? "Pick a colour" : session.tool.title).bwFont(.secondary).foregroundStyle(.bwTextHeading)
                options
            }
            .padding(.horizontal, BWSpace.xl)
        }
        .frame(height: 56)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .background(.bwBgSurface)
    }

    @ViewBuilder
    private var options: some View {
        switch session.tool {
        case .select:
            hint("Tap a hold. Drag it to move it.")
        case .add:
            Picker("Kind of the new hold", selection: $session.addsFoot) {
                Text("Hand").tag(false)
                Text("Foot").tag(true)
            }
            .pickerStyle(.segmented)
            .frame(width: 130)
            Slider(value: $session.addRadius, in: 0.004...0.08)
                .frame(width: 140)
                .accessibilityLabel("Size of the new hold")
        case .remove:
            hint("Tap a hold to remove it.")
        case .shape:
            shape
        case .colour:
            HoldSwatches(selected: session.paint) { session.paint = HoldPaint(color: $0) }
        case .mark:
            hint("Tap holds that changed.")
        }
    }

    @ViewBuilder
    private var shape: some View {
        if session.tools == nil {
            hint("Cutting and joining need your instance.")
        } else if session.isToolBusy {
            EmptyView()
        } else if model.hasChanges {
            hint(HoldToolsText.saveFirst)
        } else if let hold = model.selected, !hold.isNew {
            Button(HoldToolsText.splitLabel, systemImage: "scissors") { session.tools?.startSplit(hold.id) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
            Button(HoldToolsText.mergeLabel, systemImage: "circle.circle") { session.tools?.startMerge(hold.id) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        } else {
            hint("Tap a hold to cut or join.")
        }
    }

    private func hint(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}
