import SwiftUI

/// The attempts question on its own, for a session that ended here without a rating sheet.
struct HealthAttemptsSheet: View {
    let ended: HealthEndedSession

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        BWPage {
            Text("Session ended")
                .bwFont(.pageTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            HealthAttemptsCard(ended: ended) { dismiss() }
            Button("Skip") { dismiss() }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
        .presentationDetents([.large])
        .presentationBackground(.bwBg)
    }
}
