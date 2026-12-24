import SwiftUI

/// A button of the picked hold's card: all of them are equally wide, so four fit in one row on every iPhone.
struct HoldCardButtonStyle: ButtonStyle {
    var isDanger = false
    /// Switched on, as "Changed" is for a marked hold.
    var isOn = false

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: BWRadius.md)
        configuration.label
            .bwFont(.compactButton)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, BWSpace.s)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(isOn ? Color.bwBgSurface : isDanger ? .bwAccent : .bwTextHeading)
            .background(isOn ? Color.bwTextHeading : configuration.isPressed ? .bwBgSurfaceAlt : .bwBgSurface, in: shape)
            .overlay { shape.strokeBorder(isDanger ? Color.bwAccent : .bwBorder, lineWidth: isDanger ? 1.5 : 1) }
            .contentShape(.rect)
            .modifier(BWButtonState(isPressed: configuration.isPressed))
    }
}
