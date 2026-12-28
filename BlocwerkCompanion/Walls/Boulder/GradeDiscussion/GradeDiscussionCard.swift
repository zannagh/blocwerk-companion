import SwiftUI

/// What climbers and setters say about a disputed grade, apart from the comments: an open round with its messages and
/// the field to write one, or a closed one as a slim row.
struct GradeDiscussionCard: View {
    let model: GradeDiscussionModel
    let place: BoulderPlace
    /// The grade most people gave instead, while the setters have not decided.
    var leading: String?

    @Environment(\.wallDataSource) private var source
    @Environment(ModerationStore.self) private var moderation

    var body: some View {
        if let discussion = model.discussion {
            if discussion.isOpen {
                open(discussion)
            } else {
                GradeDiscussionSettled(
                    discussion: discussion, place: place, isShowing: model.showsClosed
                ) { Task { await model.toggleClosed(service) } }
            }
        }
    }

    private func open(_ discussion: GradeDiscussion) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            head(discussion)
            Text("Only about this grade. It closes when the setters decide.")
                .bwFont(.caption)
                .foregroundStyle(.bwTextSecondary)
            ForEach(shown(discussion)) { message in
                GradeDiscussionMessageRow(message: message, place: place) {
                    Task { await model.delete(service, message) }
                }
            }
            if discussion.canPost {
                GradeDiscussionCompose(model: model, prompt: prompt) { Task { await model.send(service) } }
            }
            if let refusal = model.refusal {
                BWNotice(text: refusal, kind: .danger)
            }
        }
        .padding(BWSpace.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(.bwBorder) }
        .overlay(alignment: .leading) {
            UnevenRoundedRectangle(topLeadingRadius: BWRadius.lg, bottomLeadingRadius: BWRadius.lg)
                .fill(.bwAccent)
                .frame(width: 4)
        }
        .accessibilityElement(children: .contain)
    }

    private func head(_ discussion: GradeDiscussion) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) { headParts(discussion) }
            VStack(alignment: .leading, spacing: BWSpace.s) { headParts(discussion) }
        }
    }

    @ViewBuilder
    private func headParts(_ discussion: GradeDiscussion) -> some View {
        Text("Grade discussion")
            .bwFont(.itemName)
            .foregroundStyle(.bwTextHeading)
            .accessibilityAddTraits(.isHeader)
        BWChip(text: pill(discussion))
    }

    /// "Open · 6A+ vs 6B".
    private func pill(_ discussion: GradeDiscussion) -> String {
        guard let set = discussion.setGrade, let leading else {
            return "Open"
        }
        return "Open · \(set) vs \(leading)"
    }

    private var prompt: String {
        leading.map { "Say why you think it is \($0)…" } ?? "Say why you think the grade is off…"
    }

    private func shown(_ discussion: GradeDiscussion) -> [GradeDiscussionMessage] {
        discussion.messages.filter { !moderation.hides($0.id, by: $0.authorId) }
    }

    private var service: (any GradeDiscussionService)? {
        source.map(GradeDiscussionServices.service(for:))
    }
}
