import SwiftUI

/// What was logged today, read again after every go that was sent; nothing to show offline but the goes still waiting.
struct SessionLogCard: View {
    let service: (any ActivityService)?
    /// The zone the instance counts this person's days in.
    let zone: TimeZone

    @State private var day: DayResponse?
    @State private var reads = 0

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Logged today")
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityAddTraits(.isHeader)
            if let day, !isEmpty(day) {
                SummaryGroups(boulders: day.boulders, hangboard: day.hangboard, pullups: day.pullups)
            } else {
                Text(day == nil ? "Shows here once the instance answers." : "Nothing yet.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
        .task(id: [zone.identifier, "\(reads)"]) {
            if let answer = try? await service?.day(.today(in: zone)) {
                day = answer
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .climbingSessionChanged)) { _ in
            reads += 1
        }
    }

    private func isEmpty(_ day: DayResponse) -> Bool {
        day.boulders.isEmpty && day.hangboard.isEmpty && day.pullups.isEmpty
    }
}
