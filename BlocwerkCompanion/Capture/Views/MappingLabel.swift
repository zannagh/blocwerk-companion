import SwiftUI

/// The wall found so far in square metres, with a dot that pulses while new surface arrives:
/// the app is working even before anything turns green.
struct MappingLabel: View {
    let area: Float
    let isMapping: Bool

    @State private var pulse = false

    var body: some View {
        HStack(spacing: BWSpace.s) {
            Circle()
                .fill(isMapping ? Color.bwAccent : Color.bwTextSecondary.opacity(0.5))
                .frame(width: 7, height: 7)
                .scaleEffect(isMapping && pulse ? 1.6 : 1)
                .opacity(isMapping && pulse ? 0.5 : 1)
                .animation(isMapping ? .easeInOut(duration: 0.6).repeatForever(autoreverses: true) : .default, value: pulse)
            Text(String(format: "%.1f m² wall found", area))
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .bwFont(.caption)
        .foregroundStyle(.bwTextSecondary)
        .onAppear { pulse = true }
        .accessibilityLabel(String(format: "%.1f square metres of wall found", area) + (isMapping ? ", still mapping" : ""))
    }
}
