import SwiftUI

/// The "⋯" menu on other people's content: Report, and Block or Unblock whom it is by. Nothing shows for the reader's
/// own content or without an account.
struct ModerationMenu: View {
    let target: ReportTarget
    var tint: Color = .bwTextSecondary

    @Environment(\.moderation) private var moderation
    @Environment(ModerationStore.self) private var store

    var body: some View {
        if let moderation, moderation.offers(for: target.author?.id), target.isReportable || target.author != nil {
            Menu {
                ModerationMenuItems(target: target, moderation: moderation, isBlocked: store.isBlocked(target.author?.id))
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 32, height: 32)
                    .contentShape(.rect)
            }
            .accessibilityLabel("More for this \(target.kind.noun)")
        }
    }
}
