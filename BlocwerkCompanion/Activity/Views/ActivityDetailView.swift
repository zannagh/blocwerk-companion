import SwiftUI

/// One activity: when it started, how long it ran, and its boulders and training. The length is read-only here:
/// the device API has no route to change it yet.
struct ActivityDetailView: View {
    let activityId: UUID
    var day: CalendarDay?

    @Environment(\.activityService) private var service
    @State private var model = ActivityDetailViewModel()

    var body: some View {
        BWPage {
            BWBackTitle(title: "Activity")
            switch model.state {
            case .loading:
                BWLoadingText()
            case .failed(let message):
                BWEmptyState(title: "Activity is not available", message: message)
            case .loaded(let detail):
                if let detail {
                    ActivityDetailContent(detail: detail, day: day)
                } else {
                    BWEmptyState(message: "Activity not found.")
                }
            }
        }
        .refreshable { await model.load(activityId, from: service) }
        .task(id: service?.cacheIdentity) { await model.load(activityId, from: service) }
    }
}
