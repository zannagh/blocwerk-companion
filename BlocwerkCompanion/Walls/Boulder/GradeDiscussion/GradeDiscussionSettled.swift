import SwiftUI

/// A closed discussion as a slim row: how it ended, and "Show" for its messages.
struct GradeDiscussionSettled: View {
    let discussion: GradeDiscussion
    let place: BoulderPlace
    let isShowing: Bool
    let toggle: () -> Void

    @Environment(ModerationStore.self) private var moderation

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.bwSuccessText)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .bwFont(.button)
                        .foregroundStyle(.bwTextHeading)
                    Text(detail)
                        .bwFont(.caption)
                        .foregroundStyle(.bwTextSecondary)
                }
                Spacer(minLength: 0)
                if discussion.messageCount > 0 {
                    Button(isShowing ? "Hide" : "Show", action: toggle)
                        .bwFont(.compactButton)
                        .foregroundStyle(.bwAccent)
                        .buttonStyle(.plain)
                        .frame(minHeight: 36)
                }
            }
            if isShowing {
                ForEach(shown) { message in
                    GradeDiscussionMessageRow(message: message, place: place) {}
                }
            }
        }
        .padding(BWSpace.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(.bwBorderLight) }
    }

    private var shown: [GradeDiscussionMessage] {
        discussion.messages.filter { !moderation.hides($0.id, by: $0.authorId) }
    }

    private var title: String {
        if discussion.moved, let grade = discussion.resolvedGrade {
            return "Grade settled: moved to \(grade)"
        }
        return "Grade settled: kept at \(discussion.setGrade ?? discussion.resolvedGrade ?? "the set grade")"
    }

    private var detail: String {
        var parts = ["Discussion closed"]
        if let closed = discussion.resolvedAt {
            parts.append(closed.formatted(.dateTime.month(.abbreviated).day().locale(Locale(identifier: "en_US"))))
        }
        parts.append(discussion.messageCount == 1 ? "1 message" : "\(discussion.messageCount) messages")
        return parts.joined(separator: " · ")
    }
}
