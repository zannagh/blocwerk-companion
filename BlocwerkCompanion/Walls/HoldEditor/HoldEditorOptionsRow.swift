import SwiftUI

/// The active tool's options, in one row of fixed height so the photo does not jump between tools.
struct HoldEditorOptionsRow: View {
    @Bindable var session: HoldEditorSession

    @State private var showsMore = false
    @State private var position = ScrollPosition(edge: .leading)

    private var model: HoldEditorModel {
        session.model
    }

    var body: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: BWSpace.l) {
                    // The outline's own tools need the room, and the tool bar says which tool it is.
                    if !session.isShaping && !isNaming && session.tool != .pull {
                        Text(session.tool == .colour ? "Pick a colour" : session.tool.title)
                            .bwFont(.secondary)
                            .foregroundStyle(.bwTextHeading)
                    }
                    options
                }
                .padding(.horizontal, BWSpace.xl)
            }
            .scrollPosition($position)
            // Other options begin at their start, wherever the last ones were left.
            .onChange(of: session.tool) { position.scrollTo(edge: .leading) }
            .onChange(of: model.selectedId) { position.scrollTo(edge: .leading) }
            .modifier(MoreToTheRight())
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
        case .name:
            name
        case .add:
            HoldAddOptions(look: $session.newHold)
        case .remove:
            hint("Tap a hold to remove it.")
        case .shape:
            shape
        case .colour:
            HoldSwatches(selected: session.paint) { session.paint = HoldPaint(color: $0) }
        case .copy:
            HoldCopyOptions(session: session)
        case .mark:
            hint("Tap holds that changed.")
        case .pull:
            HoldPullOptions(session: session)
        }
    }

    /// The name's field has the row to itself: it says "Name" while it is empty.
    private var isNaming: Bool {
        session.tool == .name && model.selected != nil
    }

    @ViewBuilder
    private var name: some View {
        if let hold = model.selected {
            HoldNameField(hold: hold, model: model, takesKeyboard: true)
                .containerRelativeFrame(.horizontal) { width, _ in width - 2 * BWSpace.xl }
        } else {
            hint("Tap a hold to name it.")
        }
    }

    @ViewBuilder
    private var shape: some View {
        if session.isToolBusy {
            EmptyView()
        } else if !session.isShaping {
            hint(model.offers.joins ? "Tap the hold to reshape, cut or join." : "Tap the hold to reshape it.")
        } else {
            Picker("What a finger does to the outline", selection: $session.outlineTool) {
                ForEach(OutlineTool.allCases, id: \.self) { Text($0.title) }
            }
            .pickerStyle(.segmented)
            // Four of them beside "more" on a phone 320 points wide; what follows is scrolled to.
            .frame(width: 236)
            if session.outlineTool == .brush || session.outlineTool == .eraser {
                Slider(value: $session.brushRadius, in: HoldEditorSession.brushRadii) { session.isSizingBrush = $0 }
                    .frame(width: 100)
                    .accessibilityLabel(session.outlineTool == .brush ? "Size of the brush" : "Size of the eraser")
            } else if session.outlineTool == .points, session.pickedPoint != nil {
                Button("Point", systemImage: "trash") { session.removePoint() }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityLabel("Remove point")
            }
        }
    }

    private func hint(_ text: String) -> some View {
        HoldOptionsHint(text: text)
    }
}
