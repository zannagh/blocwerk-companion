import SwiftUI

/// The boulder page's "Activity", as the web's `BoulderActivityFeed`: five a page, newest first. The reader's goes the
/// instance does not list yet stand first, and × on an own go deletes it.
struct BoulderActivityCard: View {
    let model: ActivityLogModel
    /// The signed-in reader, who made the queued goes.
    let reader: Account?
    let queued: [QueuedGo]
    /// Logged goes whose delete is on its way.
    let deleted: Set<UUID>
    let takeBack: (QueuedGo) -> Void
    let delete: (UUID) -> Void

    @Environment(\.wallDataSource) private var source
    @State private var taps = DeleteTaps()

    var body: some View {
        BWCard(title: "Activity") {
            ActivityLogList(model: model, service: source.map(ActivityLogs.service(for:)), pinned: pinned.count, deleted: deleted) {
                ForEach(pinned) { go in
                    BoulderActivityRow(
                        author: AuthorAvatar(id: reader?.id, name: readerName, avatarUrl: reader?.avatarUrl),
                        text: ActivityText.go(go.type.rawValue, by: readerName, laps: go.laps),
                        climbed: ActivityText.climbed(at: go.at, loggedAt: .now), moment: go.at, isWaiting: go.isWaiting,
                        delete: go.isWaiting ? { taps.take { takeBack(go) } } : nil)
                }
            } row: { entry in
                BoulderActivityRow(
                    author: AuthorAvatar(id: entry.userId, name: entry.userName, avatarUrl: entry.avatarUrl),
                    text: ActivityText.boulderLine(entry), climbed: ActivityText.climbed(entry), moment: entry.timestamp,
                    delete: entry.attemptId.map { id in { taps.take { delete(id) } } },
                    change: entry.attemptId.map {
                        ClimbMoveTarget(id: $0, kind: .attempt, type: AscentType(rawValue: entry.details ?? "") ?? .attempt)
                    })
            }
        }
        .onChange(of: rowIds) { taps.listMoved() }
    }

    /// The rows as they stand, to see them move.
    private var rowIds: [UUID] {
        pinned.map(\.id) + (model.current?.items ?? []).filter { !($0.attemptId.map(deleted.contains) ?? false) }.map(\.id)
    }

    /// On the newest page only, like any new row.
    private var pinned: [QueuedGo] {
        (model.current?.page ?? 0) == 0 ? queued : []
    }

    private var readerName: String {
        reader?.displayName ?? "You"
    }
}
