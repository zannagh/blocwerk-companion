import SwiftUI

/// The active tool's options, in one row of fixed height so the photo does not jump between tools.
struct HoldEditorOptionsRow: View {
    @Bindable var session: HoldEditorSession

    @State private var showsMore = false

    private var model: HoldEditorModel {
        session.model
    }

    var body: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: BWSpace.l) {
                    // The outline's own tools need the room, and the tool bar says which tool it is.
                    if !session.isShaping {
                        Text(session.tool == .colour ? "Pick a colour" : session.tool.title)
                            .bwFont(.secondary)
                            .foregroundStyle(.bwTextHeading)
                    }
                    options
                }
                .padding(.horizontal, BWSpace.xl)
            }
            if session.isShaping {
                Button { showsMore = true } label: {
                    Image(systemName: "ellipsis").frame(width: 56, height: 56).contentShape(.rect)
                }
                .foregroundStyle(.bwTextHeading)
                .accessibilityLabel("More for this outline")
            }
        }
        .frame(height: 56)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .background(.bwBgSurface)
        .sheet(isPresented: $showsMore) {
            HoldEditorRelativesSheet(session: session)
        }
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
        case .copy:
            if let source = session.lookSource {
                hint("Copying \(HoldEditorText.name(source)). Tap holds.")
                Button("Again") { session.copiedHoldId = nil }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityLabel("Pick another hold to copy from")
            } else {
                hint("Tap the hold to copy from.")
            }
        case .mark:
            hint("Tap holds that changed.")
        }
    }

    @ViewBuilder
    private var shape: some View {
        if session.isToolBusy {
            EmptyView()
        } else if !session.isShaping {
            hint("Tap the hold to reshape, cut or join.")
        } else {
            Picker("What a finger does to the outline", selection: $session.outlineTool) {
                ForEach(OutlineTool.allCases, id: \.self) { Text($0.title) }
            }
            .pickerStyle(.segmented)
            .frame(width: 200)
            if session.outlineTool != .points {
                Slider(value: $session.brushRadius, in: HoldEditorSession.brushRadii) { session.isSizingBrush = $0 }
                    .frame(width: 100)
                    .accessibilityLabel(session.outlineTool == .brush ? "Size of the brush" : "Size of the eraser")
            } else if session.pickedPoint != nil {
                Button("Point", systemImage: "trash") { session.removePoint() }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityLabel("Remove point")
            }
        }
    }

    private func hint(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}
