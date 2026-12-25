import SwiftUI

/// Close, undo and redo, and save.
struct WallBorderTopBar: View {
    let model: WallBorderModel?
    let close: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            icon("Close", "xmark", action: close)
            Text(WallBorderText.title)
                .bwFont(.secondary).foregroundStyle(.bwTextHeading)
                .lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 0)
            if let model, model.session != nil {
                icon("Undo", "arrow.uturn.backward") { model.undo() }
                    .disabled(!model.canUndo)
                icon("Redo", "arrow.uturn.forward") { model.redo() }
                    .disabled(!model.canRedo)
                Button(model.isSaving ? "Saving..." : "Save") {
                    Task { await model.save() }
                }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                .disabled(!model.canSave)
            }
        }
        .padding(.horizontal, BWSpace.xs)
        .frame(minHeight: 52)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .background(.bwBgSurface)
    }

    private func icon(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(HoldEditorIconStyle())
        .accessibilityLabel(title)
    }
}
