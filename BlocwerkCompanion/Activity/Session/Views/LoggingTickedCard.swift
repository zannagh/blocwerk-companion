import SwiftUI

/// "What you ticked": the boulders of the session's activity (its day, from an older instance), read again after every
/// tick that was sent.
struct LoggingTickedCard: View {
    let session: ClimbingSession
    let service: (any ActivityService)?
    /// The zone the instance counts this person's days in.
    let zone: TimeZone

    @State private var boulders: [BoulderAttemptSummary]?
    @State private var reads = 0

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("What you ticked")
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityAddTraits(.isHeader)
            if let boulders, !boulders.isEmpty {
                ForEach(Array(boulders.enumerated()), id: \.offset) { row in
                    BoulderSummaryRow(boulder: row.element)
                }
            } else {
                Text(boulders == nil ? "Shows here once the instance answers." : "Nothing yet.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
        .task(id: [session.id.uuidString, session.activityId?.uuidString ?? "", zone.identifier, "\(reads)"]) {
            if let service, let ticked = await session.ticked(using: service, zone: zone) {
                boulders = ticked
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .climbingSessionChanged)) { _ in
            reads += 1
        }
    }
}
