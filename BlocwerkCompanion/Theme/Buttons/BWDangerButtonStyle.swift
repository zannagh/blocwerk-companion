import SwiftUI

struct BWDangerButtonStyle: ButtonStyle {
    var compact = false
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: BWRadius.md)
        BWButtonChrome(compact: compact, fullWidth: fullWidth) {
            configuration.label
        }
        .foregroundStyle(configuration.isPressed ? Color.bwOnAccent : .bwAccent)
        .background(configuration.isPressed ? Color.bwAccentFill : .clear, in: shape)
        .overlay { shape.strokeBorder(.bwAccent, lineWidth: 1.5) }
        .modifier(BWButtonState(isPressed: configuration.isPressed))
    }
}

extension ButtonStyle where Self == BWDangerButtonStyle {
    static var bwDanger: BWDangerButtonStyle { BWDangerButtonStyle() }
}
