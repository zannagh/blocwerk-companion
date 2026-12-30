import SwiftUI

/// A date picker with its title. With large text the title stands above it and the picker stops growing: side by side it
/// pushes the whole page wider than the screen.
struct SettingPlanPickerRow<Picker: View>: View {
    let title: String
    @ViewBuilder let picker: Picker

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: BWSpace.m) {
                    Text(title).accessibilityHidden(true)
                    picker
                        .labelsHidden()
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                picker
            }
        }
        .bwFont(.secondary)
        .foregroundStyle(.bwText)
        .frame(minHeight: 44)
    }
}
