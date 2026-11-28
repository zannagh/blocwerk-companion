import SwiftUI

/// `FLASH`, `SEND` or `ATTEMPT`, in the result's colours.
struct ResultBadge: View {
    let result: String

    var body: some View {
        Text(result)
            .font(.system(size: 10.4, weight: .semibold))
            .textCase(.uppercase)
            .foregroundStyle(foreground)
            .padding(.horizontal, BWSpace.s)
            .padding(.vertical, 1)
            .background(background, in: .rect(cornerRadius: 3))
    }

    private var foreground: Color {
        switch result.lowercased() {
        case "flash": .bwLabelFlash
        case "send": .bwSuccessText
        default: .bwWarningText
        }
    }

    private var background: Color {
        switch result.lowercased() {
        case "flash": BWDynamicColor(light: 0xFBE9E7, dark: 0x3D1F17).color
        case "send": .bwSuccessBg
        default: .bwWarningBg
        }
    }
}
