import SwiftUI

/// The way to the Finish sheet, under the photo.
struct WallTrainingFinishCard: View {
    let project: TrainingProject
    let labels: TrainingLabelModel
    /// After sending: the page reads the project and the labels again.
    let changed: () async -> Void
    let markPeople: () -> Void

    @State private var model: TrainingFinishModel?
    @State private var isShown = false

    var body: some View {
        BWCard(title: "Finish") {
            Text("Three questions, then the photo goes to an administrator, who decides whether it is used.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            if let blocked = labels.confirmBlocked {
                BWNotice(text: blocked, kind: .warning)
            }
            Button("Finish this photo") {
                model = model ?? TrainingFinishModel(project: project, labels: labels)
                isShown = true
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .disabled(labels.confirmBlocked != nil)
        }
        .sheet(isPresented: $isShown) {
            if let model {
                TrainingFinishSheet(
                    model: model, sent: { answer in Task { await sent(answer) } }, markPeople: markPeople,
                    loadNewest: { Task { await labels.load() } })
            }
        }
    }

    private func sent(_ answer: String) async {
        await changed()
        labels.showConfirmAnswer(answer, taken: true)
    }
}
