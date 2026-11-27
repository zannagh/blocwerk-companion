import SwiftUI

/// A bordered text field with the accent focus ring. Set keyboard options on the outside.
struct BWInputField: View {
    let title: String
    @Binding var text: String

    @FocusState private var isFocused: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: BWRadius.md)
        TextField(title, text: $text)
            .focused($isFocused)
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
}
