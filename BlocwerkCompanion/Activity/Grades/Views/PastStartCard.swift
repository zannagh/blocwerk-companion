import SwiftUI

/// "Start a session now?": a start was refused because a past session is still open for logging. One tap finishes it and
/// starts; the other leaves it open.
struct PastStartCard: View {
    let session: ClimbingSession
    let isBusy: Bool
    let finishAndStart: () -> Void
    let keep: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            Text("Start a session now?")
                .bwFont(.itemName)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Text("You are still logging \(session.longDay). Finish that first, then today's climbs start a new session.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            Button(isBusy ? "Starting..." : "Finish \(session.shortDay) and start now", action: finishAndStart)
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(isBusy)
            Button("Keep logging", action: keep)
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .disabled(isBusy)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
    }
}
