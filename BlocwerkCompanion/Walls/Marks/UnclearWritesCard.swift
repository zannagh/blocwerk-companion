import SwiftUI

/// Writes, uploads and training sessions made on this iPhone under an earlier sign-in that the instance never named, or by an older app that stored no
/// name. The app cannot know whose they are, so it neither sends nor drops them: the reader says.
struct UnclearWritesCard: View {
    let queue: MarkQueue

    @Environment(AuthStore.self) private var auth
    @Environment(InstanceStore.self) private var instances
    @Environment(UploadCenter.self) private var uploads
    /// Counted up when the kept sessions were claimed or deleted here.
    @State private var answers = 0
    @State private var asksToDelete = false

    var body: some View {
        // Read here and not in a task: a card that is not there runs none, so with only sessions it would never come.
        let sessions = sessions(after: answers)
        let items = queue.unclear.map(UnclearItem.init) + sessions.map(UnclearItem.init)
            + uploads.unclear(on: instance, reader: auth.markReader).map(UnclearItem.init)
        // While another instance is being opened, the key is still the one of the instance before.
        if !items.isEmpty, auth.keyReadFor == instances.active {
            card(items)
        }
    }

    private var instance: String {
        queue.partition ?? ""
    }

    private func sessions(after answers: Int) -> [StoredTrainingDraft] {
        TrainingDraftStore().unclear(instance: instance, reader: auth.markReader)
    }

    private func send() {
        let reader = auth.markReader
        queue.claimUnclear()
        TrainingDraftStore().claimUnclear(instance: instance, reader: reader)
        answers += 1
        if let client = auth.client {
            Task { await uploads.claimUnclear(on: instance, reader: reader, client: client) }
        }
    }

    private func delete() {
        queue.deleteUnclear()
        TrainingDraftStore().deleteUnclear(instance: instance, reader: auth.markReader)
        uploads.deleteUnclear(on: instance, reader: auth.markReader)
        answers += 1
    }

    private func card(_ items: [UnclearItem]) -> some View {
        BWCard(title: UnclearWrites.title) {
            Text(UnclearWrites.summary(items) + " Send them if they are yours. If someone else used this iPhone, they may be theirs.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            HStack(spacing: BWSpace.m) {
                Button("Send as mine") { send() }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                Button("Delete") { asksToDelete = true }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .confirmationDialog(
                        items.count == 1 ? "Delete this change?" : "Delete these \(items.count) changes?",
                        isPresented: $asksToDelete, titleVisibility: .visible
                    ) {
                        Button("Delete", role: .destructive) { delete() }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("They were never sent and cannot be brought back.")
                    }
            }
        }
    }
}
