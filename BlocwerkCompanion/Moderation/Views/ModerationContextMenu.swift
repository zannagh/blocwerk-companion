import SwiftUI

/// The moderation menu's buttons on a long press and as VoiceOver actions, so a row can stay one element. Nothing
/// for the reader's own content or without an account.
struct ModerationContextMenu: ViewModifier {
    let target: ReportTarget?
    var removeForEveryone: (() -> Void)?

    @Environment(\.moderation) private var moderation
    @Environment(\.barFromGym) private var barFromGym
    @Environment(ModerationStore.self) private var store

    func body(content: Content) -> some View {
        if let target, let moderation, moderation.offers(for: target.author?.id) {
            content
                .contextMenu { items(target, moderation) }
                .accessibilityActions { items(target, moderation) }
        } else {
            content
        }
    }

    @ViewBuilder
    private func items(_ target: ReportTarget, _ moderation: ModerationActions) -> some View {
        ModerationMenuItems(
            target: target, moderation: moderation, isBlocked: store.isBlocked(target.author?.id),
            barFromGym: barFromGym)
        if let removeForEveryone {
            Button("Delete for everyone", systemImage: "trash", role: .destructive, action: removeForEveryone)
        }
    }
}

extension View {
    /// Report and Block on a long press and as VoiceOver actions.
    func moderationContextMenu(_ target: ReportTarget?, removeForEveryone: (() -> Void)? = nil) -> some View {
        modifier(ModerationContextMenu(target: target, removeForEveryone: removeForEveryone))
    }
}
