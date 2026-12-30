import SwiftUI

/// The "⋯" menu on other people's content: Report, and Block or Unblock whom it is by. Nothing shows for the reader's
/// own content or without an account.
struct ModerationMenu: View {
    let target: ReportTarget
    var tint: Color = .bwTextSecondary
    /// In a clip's top left corner, as small as the "×" in the other one.
    var isOnClip = false
    /// A wall admin's "Delete for everyone"; nil for anyone else.
    var removeForEveryone: (() -> Void)?

    @Environment(\.moderation) private var moderation
    @Environment(\.barFromGym) private var barFromGym
    @Environment(ModerationStore.self) private var store
    /// A 44-point target that grows with the text size.
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 44

    var body: some View {
        if let moderation, moderation.offers(for: target.author?.id), target.isReportable || target.author != nil {
            Menu {
                ModerationMenuItems(
                    target: target, moderation: moderation, isBlocked: store.isBlocked(target.author?.id),
                    barFromGym: barFromGym)
                if let removeForEveryone {
                    Button("Delete for everyone", systemImage: "trash", role: .destructive, action: removeForEveryone)
                }
            } label: {
                if isOnClip {
                    ClipButtonFace(systemName: "ellipsis", corner: .topLeading)
                } else {
                    Image(systemName: "ellipsis")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(tint)
                        .frame(width: size, height: size)
                        .contentShape(.rect)
                }
            }
            .accessibilityLabel("More for this \(target.kind.noun)")
        }
    }
}
