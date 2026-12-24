import SwiftUI

/// The floating button to the Layers sheet, with the number of changed holds; accented while a highlight is on.
struct HoldLayersButton: View {
    let session: HoldEditorSession
    let open: () -> Void

    private var count: Int {
        EditorHighlight.changes(session.model.holds).count
    }

    var body: some View {
        Button(action: open) {
            Image(systemName: "square.3.layers.3d")
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 48, height: 48)
                .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
                .overlay(alignment: .topTrailing) {
                    if count > 0 {
                        badge
                    }
                }
        }
        .buttonStyle(.plain)
        .foregroundStyle(session.isHighlighting ? Color.bwAccent : .bwTextSecondary)
        .disabled(session.isToolBusy)
        .accessibilityLabel("Layers and highlights")
        .accessibilityValue(count == 0 ? "" : count == 1 ? "1 changed hold" : "\(count) changed holds")
        .accessibilityAddTraits(session.isHighlighting ? .isSelected : [])
    }

    private var badge: some View {
        Text("\(count)")
            .bwFont(.caption).fontWeight(.bold).monospacedDigit()
            .foregroundStyle(.bwOnAccent)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.bwAccent, in: .capsule)
            .dynamicTypeSize(...DynamicTypeSize.large)
            .fixedSize()
            .offset(x: 6, y: -6)
    }
}
