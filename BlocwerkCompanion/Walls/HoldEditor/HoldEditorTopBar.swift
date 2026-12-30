import SwiftUI

/// Close, the panel photo with arrows, undo and redo, the menu, and save.
struct HoldEditorTopBar: View {
    let session: HoldEditorSession?
    let panels: [WallPanel]
    let close: () -> Void
    let show: (WallPanel) -> Void
    /// Opens the crop tool; nil for who may not crop.
    var crop: (() -> Void)?
    /// Opens the re-detect review; nil where it cannot run (switched off on the instance, the fixtures).
    var redetect: (() -> Void)?
    /// Opens "Link holds across panels"; nil on a wall with one photo.
    var link: (() -> Void)?
    /// A phone of 320 pt (an SE, or a mini with Display Zoom): the icons give way, so that Save keeps its words.
    @State private var isNarrow = false

    static func isNarrow(width: CGFloat) -> Bool {
        width < 350
    }

    private var iconWidth: CGFloat { isNarrow ? 34 : 44 }

    var body: some View {
        HStack(spacing: 0) {
            icon("Close", "xmark", action: close)
            if let session {
                switcher(session.model.panelId)
                Spacer(minLength: 0)
                icon("Undo", "arrow.uturn.backward") { session.undo() }
                    .disabled(!session.model.history.canUndo || session.isToolBusy || session.model.isSaving)
                icon("Redo", "arrow.uturn.forward") { session.redo() }
                    .disabled(!session.model.history.canRedo || session.isToolBusy || session.model.isSaving)
                menu(session)
                    .disabled(session.isLocked)
                save(session)
            } else {
                Spacer()
            }
        }
        .padding(.horizontal, BWSpace.xs)
        .frame(minHeight: 52)
        .dynamicTypeSize(...(isNarrow ? DynamicTypeSize.xLarge : .xxLarge))
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: Bool.self) { Self.isNarrow(width: $0.size.width) } action: { isNarrow = $0 }
        .background(.bwBgSurface)
    }

    @ViewBuilder
    private func switcher(_ panelId: UUID) -> some View {
        if panels.count > 1, let index = panels.firstIndex(where: { $0.id == panelId }) {
            icon("Photo before", "chevron.left", width: isNarrow ? 28 : 36) { show(panels[index - 1]) }
                .disabled(index == 0)
            Text(isNarrow && panels.count > 9 ? "\(index + 1)/\(panels.count)" : "\(index + 1) of \(panels.count)")
                .bwFont(.secondary).foregroundStyle(.bwText).lineLimit(1).fixedSize()
                .accessibilityLabel("Photo \(index + 1) of \(panels.count)")
            icon("Next photo", "chevron.right", width: isNarrow ? 28 : 36) { show(panels[index + 1]) }
                .disabled(index == panels.count - 1)
        }
    }

    private func menu(_ session: HoldEditorSession) -> some View {
        let model = session.model
        return Menu {
            if let crop {
                Button("Crop photo", systemImage: "crop", action: crop)
                    .disabled(model.hasChanges || session.isToolBusy)
            }
            if let redetect {
                Button("Re-detect", systemImage: "wand.and.stars", action: redetect)
                    .disabled(model.hasChanges || session.isToolBusy)
            }
            if let link {
                Button(PanelLinkText.title, systemImage: "link", action: link)
                    .disabled(!session.mayLeaveForLinks)
            }
            if let tools = session.tools, tools.last != nil {
                Button(HoldToolsText.undoLabel, systemImage: "arrow.uturn.backward") {
                    Task {
                        if await tools.undo() {
                            await session.toolMadeChange()
                        }
                    }
                }
                .disabled(model.hasChanges || session.isToolBusy || tools.isBusy)
            }
            Button("Discard", systemImage: "arrow.counterclockwise", role: .destructive) { model.discard() }
                .disabled(!model.hasChanges)
        } label: {
            Image(systemName: "ellipsis").frame(width: iconWidth, height: 44)
        }
        .foregroundStyle(.bwTextHeading)
        .accessibilityLabel("More actions")
    }

    @ViewBuilder
    private func save(_ session: HoldEditorSession) -> some View {
        let model = session.model, count = model.batch.count
        if count > 0 || model.isSaving {
            Button {
                Task { await session.save() }
            } label: {
                Text(model.isSaving ? "Saving..." : "Save \(count)")
                    // The one part of the bar that gives way on a narrow phone.
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
            .disabled(session.isLocked)
            .accessibilityLabel(model.isSaving ? "Saving" : HoldEditorText.saveLabel(count))
        } else {
            Text("Saved")
                .bwFont(.secondary).foregroundStyle(.bwTextSecondary)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, isNarrow ? BWSpace.xs : BWSpace.m)
        }
    }

    private func icon(_ title: String, _ symbol: String, width: CGFloat? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: width ?? iconWidth, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(HoldEditorIconStyle())
        .accessibilityLabel(title)
    }
}
