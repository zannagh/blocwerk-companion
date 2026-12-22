import SwiftUI

/// Writes made on this iPhone under an earlier sign-in that the instance never named, or by an older app that stored no
/// name. The app cannot know whose they
/// are, so it neither sends nor drops them: the reader says.
struct UnclearWritesCard: View {
    let queue: MarkQueue

    @Environment(AuthStore.self) private var auth
    @Environment(InstanceStore.self) private var instances
    @State private var asksToDelete = false

    var body: some View {
        let marks = queue.unclear
        // While another instance is being opened, the key is still the one of the instance before.
        if !marks.isEmpty, auth.keyReadFor == instances.active {
            BWCard(title: UnclearWrites.title) {
                Text(UnclearWrites.summary(marks) + " Send them if they are yours. If someone else used this iPhone, they may be theirs.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                HStack(spacing: BWSpace.m) {
                    Button("Send as mine") { queue.claimUnclear() }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    Button("Delete") { asksToDelete = true }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                        .confirmationDialog(
                            marks.count == 1 ? "Delete this change?" : "Delete these \(marks.count) changes?",
                            isPresented: $asksToDelete, titleVisibility: .visible
                        ) {
                            Button("Delete", role: .destructive) { queue.deleteUnclear() }
                            Button("Cancel", role: .cancel) {}
                        } message: {
                            Text("They were never sent and cannot be brought back.")
                        }
                }
            }
        }
    }
}
