import SwiftUI

/// The running time and the place; a wall opens its boulders.
struct SessionTimeCard: View {
    let session: ClimbingSession

    @Environment(\.openOnWalls) private var openOnWalls

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(session.startedAt, style: .timer)
                .bwFont(.pageTitle)
                .monospacedDigit()
                .foregroundStyle(.bwTextHeading)
                .accessibilityLabel(Text("Running for \(Text(session.startedAt, style: .timer))"))
            HStack(spacing: BWSpace.m) {
                Text([session.placeName, "since " + ActivityFormat.formatted(session.startedAt, "HH:mm")]
                    .compactMap { $0 }.joined(separator: " · "))
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                Spacer(minLength: 0)
                if let openOnWalls, let wallId = session.wallId {
                    Button("Boulders") { openOnWalls(WallRequest(wallId: wallId, page: .boulders)) }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
    }
}
