import SwiftUI

/// "Recent activities": the newest few, each a link to its page.
struct RecentActivitiesSection: View {
    let activities: [ActivitySummary]

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Recent activities")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            if activities.isEmpty {
                Text("No activity yet. Start climbing!")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.xl)
            }
            ForEach(activities) { ActivityRow(activity: $0, withYear: false) }
        }
    }
}
