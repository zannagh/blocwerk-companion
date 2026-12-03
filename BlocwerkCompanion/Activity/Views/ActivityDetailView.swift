import SwiftUI

/// One activity: when it started, how long it ran and how hard it was (both editable), and its boulders and training.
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
                    content(detail)
                } else {
                    BWEmptyState(message: "Activity not found.")
                }
            }
        }
        .refreshable { await model.load(activityId, from: service) }
        .task(id: service?.cacheIdentity) { await model.load(activityId, from: service) }
        .onReceive(NotificationCenter.default.publisher(for: .healthTimesChanged)) { _ in
            Task { await model.load(activityId, from: service) }
        }
    }

    private func content(_ detail: ActivityDetail) -> some View {
        ActivityDetailContent(
            detail: detail,
            model: model,
            save: { await model.saveDuration(activityId, minutes: $0, to: service) },
            saveEffort: { await model.saveEffort(activityId, rating: $0, to: service) },
            reload: { await model.load(activityId, from: service) },
            day: day)
    }
}
