import SwiftUI

/// The body of a button that fires through `SteadyTap`: `look` draws the label, pressed or not.
struct SteadyTapButton<Look: View>: View {
    let configuration: PrimitiveButtonStyleConfiguration
    @ViewBuilder let look: (PrimitiveButtonStyleConfiguration.Label, _ isPressed: Bool) -> Look
    @State private var isPressed = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        look(configuration.label, isPressed)
            .gesture(
                SteadyTap(press: { isPressed = $0 && isEnabled }) {
                    if isEnabled {
                        configuration.trigger()
                    }
                })
    }
}
