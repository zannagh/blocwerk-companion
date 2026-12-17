import SwiftUI

/// One reason in the report sheet, picked like a radio button.
struct ReportReasonRow: View {
    let reason: ReportReason
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            HStack {
                Text(reason.label)
                    .bwFont(.body)
                    .foregroundStyle(.bwText)
                Spacer()
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isSelected ? .bwAccent : .bwTextSecondary)
            }
            .frame(minHeight: 40)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
