import SwiftUI

/// The second page: every activity in the progression window.
struct ActivityListPage: View {
    let content: ActivityContent

    var body: some View {
        BWPage {
            Text("All activities")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Text("\(content.activities.count) activities in the last \(content.progression.windowDays) days")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if content.activities.isEmpty {
                Text("No activities in this window.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.xl)
            }
            ForEach(content.activities) { ActivityRow(activity: $0, withYear: true) }
        }
    }
}
