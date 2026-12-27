import SwiftUI

/// The second page: every activity in the progression window, each deletable by a swipe where the instance allows.
struct ActivityListPage: View {
    let model: ActivityViewModel
    let content: ActivityContent

    var body: some View {
        BWPage {
            Text("All activities")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Text("\(content.activities.count) \(content.activities.count == 1 ? "activity" : "activities") in the last \(content.progression.windowDays) days")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if content.activities.isEmpty {
                Text("No activities in this window.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.xl)
            }
            ForEach(content.activities) { activity in
                ActivityRow(activity: activity, withYear: true, delete: model.activityDelete.map { delete in { delete(activity.id) } })
            }
        }
        .swipeRowGroup()
        .bwToast(Bindable(model).notice)
    }
}
