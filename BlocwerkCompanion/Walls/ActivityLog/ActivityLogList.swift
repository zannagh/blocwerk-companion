import SwiftUI

/// An activity log's rows, "No activity yet." when there are none, and the web's "← Newer" and "Older →". Rows of the
/// reader's own that the instance does not have yet stand above them, also while the log cannot be read.
struct ActivityLogList<Pinned: View, Row: View>: View {
    let model: ActivityLogModel
    let service: (any ActivityLogService)?
    /// How many rows `pinnedRows` draws.
    var pinned = 0
    /// The reader's logged goes whose delete is on its way: their rows are gone already.
    var deleted: Set<UUID> = []
    @ViewBuilder let pinnedRows: Pinned
    @ViewBuilder let row: (ActivityEntry) -> Row

    @Environment(ModerationStore.self) private var moderation

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            if let failure = model.failure {
                BWNotice(text: failure, kind: .info)
            }
            pinnedRows
            if let page = model.current {
                // The instance leaves blocked people out; a page read before a block is filtered here.
                let items = moderation.visible(page.items).filter { !($0.attemptId.map(deleted.contains) ?? false) }
                ForEach(items) { row($0) }
                if items.isEmpty, pinned == 0 {
                    Text("No activity yet.").bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                pager(page)
            } else if model.failure == nil {
                BWLoadingText()
            }
        }
    }

    @ViewBuilder
    private func pager(_ page: ActivityLogPage) -> some View {
        if page.page > 0 || page.hasOlder {
            HStack(spacing: BWSpace.m) {
                if page.page > 0 {
                    Button("← Newer") { Task { await model.load(page: page.page - 1, from: service) } }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
                if page.hasOlder {
                    Button("Older →") { Task { await model.load(page: page.page + 1, from: service) } }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            }
        }
    }
}
