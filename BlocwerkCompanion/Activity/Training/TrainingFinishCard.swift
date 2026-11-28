import SwiftUI

/// "Session Complete": two totals, a line of detail and the way back.
struct TrainingFinishCard: View {
    let stats: [(value: String, label: String)]
    let detail: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: BWSpace.xxl) {
            Text("Session Complete")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwSuccessText)
            HStack(spacing: BWSpace.xxl) {
                ForEach(Array(stats.enumerated()), id: \.offset) { entry in
                    VStack(spacing: BWSpace.xxs) {
                        Text(entry.element.value).bwFont(.stat).foregroundStyle(.bwTextHeading)
                        Text(entry.element.label).bwFont(.small).foregroundStyle(.bwTextSecondary)
                    }
                }
            }
            Text(detail).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            Button("Back to Activity") { dismiss() }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .padding(.horizontal, BWSpace.xxxl)
        .background(.bwBgSurface, in: .rect(cornerRadius: 16))
        .bwShadow(.md)
    }
}
