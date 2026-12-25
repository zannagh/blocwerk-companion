import SwiftUI

/// A bordered text field with the accent focus ring. Set keyboard options on the outside. `isSecure` hides what is
/// typed (a password).
struct BWInputField: View {
    let title: String
    @Binding var text: String
    var isSecure = false
    /// The field was left, by Return or by going elsewhere.
    var onLeave: () -> Void = {}

    @FocusState private var isFocused: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: BWRadius.md)
        field
            .focused($isFocused)
            .onChange(of: isFocused) { _, focused in
                if !focused {
                    onLeave()
                }
            }
            .bwFont(.body)
            .foregroundStyle(.bwText)
            .padding(.vertical, 11)
            .padding(.horizontal, 14)
            .background(.bwInputBg, in: shape)
            .overlay { shape.strokeBorder(isFocused ? Color.bwAccent : .bwBorder, lineWidth: 1.5) }
            .background {
                if isFocused {
                    shape.inset(by: -3).fill(.bwAccentSoft)
                }
            }
            .animation(.easeOut(duration: 0.15), value: isFocused)
    }

    @ViewBuilder
    private var field: some View {
        if isSecure {
            SecureField(title, text: $text)
        } else {
            TextField(title, text: $text)
        }
    }
}
