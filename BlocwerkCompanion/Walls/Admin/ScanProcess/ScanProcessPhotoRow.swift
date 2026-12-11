import SwiftUI

/// One photo in "Process this scan": ticked to go with it, and its panel column and row.
struct ScanProcessPhotoRow: View {
    @Binding var choice: ScanProcessPhoto

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Toggle(choice.file, isOn: $choice.use)
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
            if choice.use {
                Stepper("Panel column \(choice.col)", value: $choice.col, in: ScanProcessPhoto.panelRange)
                    .accessibilityLabel("Panel column of \(choice.file)")
                Stepper("Panel row \(choice.row)", value: $choice.row, in: ScanProcessPhoto.panelRange)
                    .accessibilityLabel("Panel row of \(choice.file)")
            }
        }
        .bwFont(.small)
    }
}
