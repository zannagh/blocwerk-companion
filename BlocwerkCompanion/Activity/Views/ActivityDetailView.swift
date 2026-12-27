import SwiftUI

/// One activity: when it started, how long it ran, how hard it was and how good (all editable), and its boulders and training
/// (each hangboard and pull-up row deletes by a swipe to the left).
struct ActivityDetailView: View {
    let activityId: UUID
    var day: CalendarDay?

    @Environment(\.activityService) private var service
    @State private var model = ActivityDetailViewModel()

    var body: some View {
        BWPage {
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
        .swipeRowGroup()
        .changesSessionTime { await model.load(activityId, from: service) }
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
            saveRating: { await model.saveRating(activityId, rating: $0, to: service) },
            reload: { await model.load(activityId, from: service) },
            day: day,
            deleteTraining: { kind, id in
                Task { await model.deleteTraining(kind, id: id, of: activityId, from: service) }
            })
    }
}
