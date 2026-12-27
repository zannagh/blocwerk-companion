import SwiftUI

/// One row of a boulder's activity, as the web's: picture, what they did, when, and × on the reader's own go.
struct BoulderActivityRow: View {
    let author: AuthorAvatar
    let text: String
    /// "climbed Nov 28, 2026", for a go logged on another day.
    var climbed: String?
    let moment: Date
    var isWaiting = false
    /// Nil where there is nothing to delete.
    var delete: (() -> Void)?
    /// The reader's own logged go, whose day can change.
    var change: ClimbMoveTarget?

    var body: some View {
        HStack(spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                author
                VStack(alignment: .leading, spacing: 0) {
                    Text(text).bwFont(.secondary).foregroundStyle(.bwText)
                    if let note {
                        Text(note).bwFont(.caption).foregroundStyle(.bwTextSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(RelativeTime.text(moment))
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            .accessibilityElement(children: .combine)
            if let change {
                ChangeDayButton(target: change)
            }
            if let delete {
                Button(action: delete) {
                    // The size is the label's, so all of it takes the tap.
                    Label("Delete this log", systemImage: "xmark")
                        .labelStyle(.iconOnly)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.bwTextSecondary)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                // The cross ends where the other rows' times do, near the card's edge.
                .padding(.trailing, -BWSpace.l)
                .padding(.leading, -BWSpace.m)
            }
        }
        .frame(minHeight: 44)
    }

    private var note: String? {
        let parts = [climbed, isWaiting ? "waiting to sync" : nil].compactMap(\.self)
        guard let first = parts.first else {
            return nil
        }
        return ([first.prefix(1).uppercased() + first.dropFirst()] + parts.dropFirst()).joined(separator: " · ")
    }
}
