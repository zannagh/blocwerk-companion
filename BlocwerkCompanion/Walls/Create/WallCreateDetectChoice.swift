import SwiftUI

/// "Hold Detection": the web's two choices once a photo is there.
struct WallCreateDetectChoice: View {
    @Binding var autoDetect: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Hold Detection").bwFont(.small).foregroundStyle(.bwTextSecondary)
            option("Auto-detect holds", isOn: autoDetect) { autoDetect = true }
            option("Place holds manually", isOn: !autoDetect) { autoDetect = false }
        }
    }

    private func option(_ title: String, isOn: Bool, choose: @escaping () -> Void) -> some View {
        Button(action: choose) {
            Label(title, systemImage: isOn ? "largecircle.fill.circle" : "circle")
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}
