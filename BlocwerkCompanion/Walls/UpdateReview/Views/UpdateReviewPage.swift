import SwiftUI

/// "Review the update": the web's one review of a prepared wall update, native. Panel and group pills, the shown group's
/// items one at a time, Undo of the last answer, "answer all" per group, and Apply below; then the run to done.
struct UpdateReviewPage: View {
    let wallId: UUID
    let runId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(\.dismiss) private var dismiss
    @State private var model: UpdateReviewModel
    @State private var apply: UpdateApplyModel
    @State private var asksAll = false

    init(wallId: UUID, runId: UUID) {
        self.wallId = wallId
        self.runId = runId
        _model = State(initialValue: UpdateReviewModel(wallId: wallId, runId: runId))
        _apply = State(initialValue: UpdateApplyModel(wallId: wallId, runId: runId))
    }

    var body: some View {
        NavigationStack {
            BWPage {
                BWPageTitle("Review the update")
                if let failure = model.failure {
                    BWNotice(text: failure, kind: .danger)
                }
                if !model.pending.unsaved.isEmpty, !model.isSending {
                    BWNotice(text: ReviewCopy.unsaved(model.pending.unsaved.count), kind: .warning)
                    Button("Retry") { model.retry(client: client) }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
                if let failure = apply.failure {
                    BWNotice(text: failure, kind: .danger)
                }
                if apply.isDiscarded || apply.isFinished || apply.run?.isWorking == true {
                    UpdateRunStatusCard(apply: apply)
                } else if let board = model.board {
                    content(board)
                    UpdateApplyPanel(
                        apply: apply, counts: board.counts, unsaved: model.pending.unsaved.count, writing: model.isWriting,
                        onApply: { Task { await apply.apply(client) } }, onDiscard: { Task { await apply.discard(client) } })
                } else if model.failure == nil {
                    BWLoadingText()
                }
            }
            .refreshable {
                await reload()
                apply.askToFollow()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
        .accessibilityAction(.escape) { dismiss() }
        .task {
            // Answers ask this task to read the run again; it ends, and stops following, when the page goes away.
            model.onAnswered = { apply.askToFollow() }
            await reload()
            await apply.followWhenAsked(client)
        }
        .confirmationDialog(allLabel, isPresented: $asksAll, titleVisibility: .visible) {
            Button("Yes, answer all") { Task { await model.acceptAll(client: client) } }
        } message: {
            Text(allQuestion)
        }
    }

    @ViewBuilder
    private func content(_ board: ReviewBoard) -> some View {
        ReviewFilters(model: model, board: board)
        if let item = model.current {
            ReviewItemCard(
                item: item, runId: runId, client: client, canSkip: board.queue.count > 1,
                answer: { model.answer(item, $0, client: client) }, skip: model.skip)
                .id(item.key)
        } else {
            Text(ReviewCopy.empty(allAnswered: board.counts.toCheck == 0))
                .bwFont(.body).foregroundStyle(.bwTextSecondary)
        }
        if let last = model.lastAnswered {
            HStack {
                Text(ReviewCopy.lastAnswer(last)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                Spacer(minLength: BWSpace.s)
                Button("Undo") { model.answer(last, .undo, client: client) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        if board.queue.count > 1, let group = board.group, group.acceptsAll {
            Button(ReviewCopy.acceptAll(group, board.queue.count)) { asksAll = true }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .disabled(model.isAccepting)
        }
        ReviewOpenLine(counts: board.counts)
    }

    private func reload() async {
        await apply.load(client)
        if apply.run?.waitsForReview != false {
            await model.load(client)
        }
    }

    private var allLabel: String {
        guard let board = model.board, let group = board.group else {
            return ""
        }
        return ReviewCopy.acceptAll(group, board.queue.count)
    }

    private var allQuestion: String {
        guard let board = model.board, let group = board.group else {
            return ""
        }
        return ReviewCopy.acceptAllQuestion(group, board.queue.count)
    }

    private var client: APIClient? {
        #if DEBUG
        if DebugLaunch.usesWallFixtures {
            return FixtureUpdateReviewProtocol.client()
        }
        #endif
        return instances.client
    }
}
