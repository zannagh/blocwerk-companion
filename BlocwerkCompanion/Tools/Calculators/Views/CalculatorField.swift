import SwiftUI

/// A labelled number field with an optional hint under it.
struct CalculatorField: View {
    let title: String
    @Binding var text: String
    var hint: String?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            Text(title).bwFont(.small).foregroundStyle(.bwTextSecondary)
            BWInputField(title: title, text: $text)
                .keyboardType(.decimalPad)
            if let hint {
                Text(hint).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        }
    }
}
