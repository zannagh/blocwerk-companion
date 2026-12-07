import SwiftUI

/// True while a panel viewer below shows the magnifier: the page and the carousel around it stop scrolling, so a long
/// drag stays with the lens instead of being taken over (and the lens closed) by a scroll.
struct PanelLensShownKey: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

extension View {
    /// Stops this scroll view or carousel while a panel viewer inside shows the magnifier.
    func holdsStillUnderLens() -> some View {
        modifier(HoldsStillUnderLens())
    }
}
