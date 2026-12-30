import SwiftUI

/// The way to the Finish sheet, under the photo.
struct WallTrainingFinishCard: View {
    let project: TrainingProject
    let labels: TrainingLabelModel
    /// After sending: the page reads the project and the labels again.
    let changed: () async -> Void
    let markPeople: () -> Void

    /// The answers, kept while the sheet is closed.
    @State private var model: TrainingFinishModel?
    /// The sheet is presented with its model: one set in the same tap as a flag is not there yet when the sheet is built,
    /// and it stays empty.
    @State private var shown: TrainingFinishModel?

    var body: some View {
        BWCard(title: "Finish") {
            Text("Three questions, then the photo goes to an administrator, who decides whether it is used.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            if let blocked = labels.confirmBlocked {
                BWNotice(text: blocked, kind: .warning)
            }
            Button("Finish this photo") {
                let finish = model ?? TrainingFinishModel(project: project, labels: labels)
                model = finish
                shown = finish
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .disabled(labels.confirmBlocked != nil)
        }
        .sheet(item: $shown) { finish in
            TrainingFinishSheet(
                model: finish, sent: { answer in Task { await sent(answer) } }, markPeople: markPeople,
                loadNewest: { Task { await labels.load() } })
        }
    }

    private func sent(_ answer: String) async {
        await changed()
        labels.showConfirmAnswer(answer, taken: true)
    }
}
