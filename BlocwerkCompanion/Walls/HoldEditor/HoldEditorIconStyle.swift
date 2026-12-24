import SwiftUI

/// The top bar's symbols: pale while they do nothing, as undo with nothing to undo.
struct HoldEditorIconStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.bwTextHeading)
            .opacity(!isEnabled ? 0.3 : configuration.isPressed ? 0.6 : 1)
    }
}
