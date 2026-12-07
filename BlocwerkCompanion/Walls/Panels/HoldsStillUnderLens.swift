import SwiftUI

/// Stops scrolling while `PanelLensShownKey` says a magnifier is up below.
struct HoldsStillUnderLens: ViewModifier {
    @State private var lensShown = false

    func body(content: Content) -> some View {
        content
            .scrollDisabled(lensShown)
            .onPreferenceChange(PanelLensShownKey.self) { lensShown = $0 }
    }
}
