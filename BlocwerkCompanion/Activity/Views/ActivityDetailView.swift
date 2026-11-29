import SwiftUI

/// One activity: when it started, how long it ran (editable), and its boulders and training.
struct ActivityDetailView: View {
    let activityId: UUID
    var day: CalendarDay?

    @Environment(\.activityService) private var service
    @State private var model = ActivityDetailViewModel()

    var body: some View {
        BWPage {
            BWBackTitle(title: "Back to activities")
            switch model.state {
            case .loading:
                BWLoadingText()
            case .failed(let message):
                BWEmptyState(title: "Activity is not available", message: message)
            case .loaded(let detail):
                if let detail {
                    ActivityDetailContent(detail: detail, model: model, save: { minutes in
                        await model.saveDuration(activityId, minutes: minutes, to: service)
                    }, day: day)
                } else {
                    BWEmptyState(message: "Activity not found.")
                }
            }
        }
        .refreshable { await model.load(activityId, from: service) }
        .task(id: service?.cacheIdentity) { await model.load(activityId, from: service) }
    }
}
