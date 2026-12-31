import SwiftUI

/// A menu picker whose words wrap and take the height they need: the system's does not at the large text sizes.
struct WrappingMenu<Choices: View>: View {
    let name: String
    let value: String
    var tint: Color = .bwAccent
    @ViewBuilder let picker: () -> Choices

    var body: some View {
        Menu {
            picker()
        } label: {
            HStack(spacing: BWSpace.s) {
                Text(value).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Image(systemName: "chevron.up.chevron.down")
            }
            .bwFont(.secondary)
            .foregroundStyle(tint)
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .accessibilityLabel(name)
        .accessibilityValue(value)
    }
}
