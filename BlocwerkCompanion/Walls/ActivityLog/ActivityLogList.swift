import SwiftUI

/// An activity log's rows, "No activity yet." when there are none, and the web's "← Newer" and "Older →".
struct ActivityLogList: View {
    let model: ActivityLogModel
    let service: (any ActivityLogService)?
    var onBoulder = false

    @Environment(ModerationStore.self) private var moderation

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            if let failure = model.failure {
                BWNotice(text: failure, kind: .info)
            }
            if let page = model.current {
                // The instance leaves blocked people out; a page read before a block is filtered here.
                let items = moderation.visible(page.items)
                ForEach(items) { ActivityLogRow(entry: $0, onBoulder: onBoulder) }
                if items.isEmpty {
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
