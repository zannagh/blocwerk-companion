import SwiftUI

/// The menu's buttons, also for a context menu: "Report …", then "Block …" or "Unblock …" for whom it is by.
struct ModerationMenuItems: View {
    let target: ReportTarget
    let moderation: ModerationActions
    let isBlocked: Bool

    var body: some View {
        if target.isReportable {
            Button("Report this \(target.kind.noun)", systemImage: "flag") { moderation.report(target) }
        }
        if let author = target.author, author.id != moderation.readerId {
            if isBlocked {
                Button("Unblock \(author.name)", systemImage: "person.crop.circle.badge.checkmark") { moderation.unblock(author) }
            } else {
                Button("Block \(author.name)", systemImage: "person.crop.circle.badge.xmark", role: .destructive) {
                    moderation.block(author)
                }
            }
        }
    }
}
