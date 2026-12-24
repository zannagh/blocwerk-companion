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
                    Text(session.tool == .colour ? "Pick a colour" : session.tool.title).bwFont(.secondary).foregroundStyle(.bwTextHeading)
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
        } else if session.pickedPoint != nil {
            Button("Remove point", systemImage: "trash") { session.removePoint() }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        } else {
            hint("Drag a point. Tap the line to add one.")
        }
    }

    private func hint(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}
