import SwiftUI

/// What to do with the border, under the photo; the buttons wrap on a narrow phone.
struct WallBorderBottomBar: View {
    let model: WallBorderModel

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(words)
                .bwFont(.small).foregroundStyle(.bwText)
                .fixedSize(horizontal: false, vertical: true)
            if model.canEdit {
                FlowRow(spacing: BWSpace.m) { buttons }
                    .disabled(model.isSaving)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(BWSpace.l)
        .background(.bwBgSurface)
    }

    private var words: String {
        guard model.canEdit else {
            return WallBorderText.adminsOnly
        }
        return model.border == nil ? WallBorderText.notDrawn : WallBorderText.drawn
    }

    @ViewBuilder
    private var buttons: some View {
        if model.border == nil {
            Button("Draw the border") { model.draw() }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        } else {
            Button("Remove point") { model.session?.removePoint() }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .disabled(model.session?.pickedPoint == nil)
            Button("Remove border") { model.remove() }
                .buttonStyle(BWDangerButtonStyle(compact: true))
        }
    }
}
