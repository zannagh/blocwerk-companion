import SwiftUI

/// A button that fires on a tap only: a touch that moves more than `TapSlop` (a swipe across it, a swipe back from
/// the edge, a scroll) cancels it. For buttons that write at once, such as logging an attempt. It stays a Button, so
/// VoiceOver and the other assistive ways in activate it as usual. The label draws itself; pressed, it dims.
struct SteadyTapButtonStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SteadyTapButton(configuration: configuration) { label, isPressed in
            label.opacity(isPressed ? 0.6 : 1)
        }
    }
}

extension PrimitiveButtonStyle where Self == SteadyTapButtonStyle {
    static var steadyTap: SteadyTapButtonStyle { SteadyTapButtonStyle() }
}
