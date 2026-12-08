import SwiftUI

/// The training pages' big full-width buttons: Start, Stop, Add Rep and Finish. They fire on a tap only, not when a
/// swipe crosses them (`SteadyTapButton`).
struct TrainingButtonStyle: PrimitiveButtonStyle {
    let fill: Color
    var size: CGFloat = 20.8
    var padding: CGFloat = 20
    var radius: CGFloat = BWRadius.card

    func makeBody(configuration: Configuration) -> some View {
        SteadyTapButton(configuration: configuration) { label, isPressed in
            label
                .font(.system(size: size, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, padding)
                .background(fill.opacity(isPressed ? 0.85 : 1), in: .rect(cornerRadius: radius))
                .contentShape(.rect(cornerRadius: radius))
                .scaleEffect(isPressed ? 0.98 : 1)
                .opacity(isEnabled ? 1 : 0.5)
        }
    }

    @Environment(\.isEnabled) private var isEnabled
}

extension Color {
    static var bwTrainingGo: Color { BWDynamicColor(light: 0x4CAF50, dark: 0x4CAF50).color }
}
