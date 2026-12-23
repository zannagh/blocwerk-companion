import SwiftUI

/// A whole row as a button. Unlike `.plain` it does not fade when disabled: the row says itself why it can't be chosen,
/// and that has to stay readable.
struct BWRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension ButtonStyle where Self == BWRowButtonStyle {
    static var bwRow: BWRowButtonStyle { BWRowButtonStyle() }
}
