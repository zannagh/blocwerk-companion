import SwiftUI

/// A point to confirm: a box and its sentence, the whole row to tap.
struct PublicWallPointRow: View {
    let text: String
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            HStack(alignment: .firstTextBaseline, spacing: BWSpace.l) {
                Image(systemName: isOn ? "checkmark.square.fill" : "square")
                    .foregroundStyle(isOn ? Color.bwAccent : .bwTextSecondary)
                    .accessibilityHidden(true)
                Text(text)
                    .bwFont(.small)
                    .foregroundStyle(.bwText)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isOn ? "Confirmed" : "Not confirmed")
    }
}
