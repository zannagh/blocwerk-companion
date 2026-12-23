import SwiftUI

/// One answer as a radio row: its name and what others see with it.
struct ShownAsRow: View {
    let title: String
    let detail: String
    let isMarked: Bool
    let pick: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: pick) {
            HStack(alignment: .firstTextBaseline, spacing: BWSpace.l) {
                Image(systemName: isMarked ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isMarked ? Color.bwAccent : .bwTextSecondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: BWSpace.xs) {
                    Text(title)
                        .bwFont(.secondary)
                        .fontWeight(.semibold)
                        .foregroundStyle(isEnabled ? Color.bwTextHeading : .bwTextSecondary)
                    Text(detail)
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isMarked ? .isSelected : [])
    }
}
