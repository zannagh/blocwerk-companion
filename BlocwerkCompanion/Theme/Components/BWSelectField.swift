import SwiftUI

/// A select as the web draws it: the chosen value at the left of a bordered field, the arrows at its right edge; a tap
/// anywhere on the field opens the choices. VoiceOver reads `title` and then the value.
struct BWSelectField<Selection: Hashable, Options: View>: View {
    let title: String
    let value: String
    @Binding var selection: Selection
    @ViewBuilder let options: () -> Options

    var body: some View {
        Menu {
            Picker(title, selection: $selection, content: options)
                .pickerStyle(.inline)
                .labelsHidden()
        } label: {
            HStack(spacing: BWSpace.m) {
                Text(value).bwFont(.body)
                Spacer(minLength: 0)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.bwTextSecondary)
            }
            .foregroundStyle(.bwText)
            .padding(.horizontal, BWSpace.xl)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.sm))
            .overlay { RoundedRectangle(cornerRadius: BWRadius.sm).strokeBorder(.bwBorder) }
            .contentShape(.rect)
        }
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}
