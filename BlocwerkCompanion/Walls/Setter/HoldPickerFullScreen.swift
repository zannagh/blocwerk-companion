import SwiftUI

/// The hold picker over the whole screen (the web's "Pick holds in full screen"): the same picks and panel, on black,
/// with the count below and × to go back to the form.
struct HoldPickerFullScreen: View {
    let model: BoulderEditorModel
    let grid: WallPanelGrid

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            HoldPickerView(model: model, grid: grid, isFullScreen: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Button("Close full screen", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.black.opacity(0.55), in: .circle)
                .padding(BWSpace.l)
        }
    }
}
