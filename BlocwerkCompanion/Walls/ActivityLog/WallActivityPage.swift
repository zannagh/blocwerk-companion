import SwiftUI

/// The wall carousel's Activity page, as the web's: the wall's activity, 20 a page, then the Settings links. It reads
/// again when the wall does (the feed's `activity.added` rows reload the wall).
struct WallActivityPage: View {
    let wallId: UUID
    /// The wall's cursor: a new one reads the newest page again.
    let cursor: String?

    @Environment(\.wallDataSource) private var source
    @State private var model: ActivityLogModel

    init(wallId: UUID, cursor: String?) {
        self.wallId = wallId
        self.cursor = cursor
        _model = State(initialValue: ActivityLogModel(wallId: wallId, pageSize: 20))
    }

    var body: some View {
        BWPage {
            BWPageTitle(WallPage.activity.title)
            ActivityLogList(model: model, service: service) {} row: { ActivityLogRow(entry: $0) }
                .bwCard(padding: BWSpace.xl)
            WallAdminLinks(wallId: wallId)
        }
        .refreshable { await model.load(from: service) }
        .task(id: "\(source?.cacheIdentity ?? "")|\(cursor ?? "")") { await model.load(from: service) }
    }

    private var service: (any ActivityLogService)? {
        source.map(ActivityLogs.service(for:))
    }
}
