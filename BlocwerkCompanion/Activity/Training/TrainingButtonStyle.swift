import SwiftUI

/// The training pages' big full-width buttons: Start, Stop, Add Rep and Finish.
struct TrainingButtonStyle: ButtonStyle {
    let fill: Color
    var size: CGFloat = 20.8
    var padding: CGFloat = 20
    var radius: CGFloat = BWRadius.card

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, padding)
            .background(fill.opacity(configuration.isPressed ? 0.85 : 1), in: .rect(cornerRadius: radius))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(isEnabled ? 1 : 0.5)
    }

    @Environment(\.isEnabled) private var isEnabled
}

extension Color {
    static var bwTrainingGo: Color { BWDynamicColor(light: 0x4CAF50, dark: 0x4CAF50).color }
}
