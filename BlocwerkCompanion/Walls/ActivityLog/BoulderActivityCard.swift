import SwiftUI

/// The boulder page's "Activity", as the web's `BoulderActivityFeed`: five a page, newest first.
struct BoulderActivityCard: View {
    let wallId: UUID
    let boulderId: UUID

    @Environment(\.wallDataSource) private var source
    @State private var model: ActivityLogModel

    init(wallId: UUID, boulderId: UUID) {
        self.wallId = wallId
        self.boulderId = boulderId
        _model = State(initialValue: ActivityLogModel(wallId: wallId, boulderId: boulderId, pageSize: 5))
    }

    var body: some View {
        BWCard(title: "Activity") {
            ActivityLogList(model: model, service: service, onBoulder: true)
        }
        .task(id: source?.cacheIdentity) { await model.load(from: service) }
    }

    private var service: (any ActivityLogService)? {
        source.map(ActivityLogs.service(for:))
    }
}
