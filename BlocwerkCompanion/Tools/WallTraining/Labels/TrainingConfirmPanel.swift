import SwiftUI

/// "Confirm", as the web's panel: why it is blocked, or "Check before confirming", the counts and warnings, then
/// Confirm. A confirmed version is read back into the project page.
struct TrainingConfirmPanel: View {
    let labels: TrainingLabelModel
    /// After Confirm, whether it was taken or refused: the page reads the project and the labels again.
    let changed: () async -> Void

    @State private var model: TrainingConfirmModel
    @State private var asksToConfirm = false

    init(labels: TrainingLabelModel, changed: @escaping () async -> Void) {
        self.labels = labels
        self.changed = changed
        _model = State(initialValue: TrainingConfirmModel(projectId: labels.projectId, service: labels.service))
    }

    var body: some View {
        BWCard(title: "Confirm") {
            Text("Confirming freezes these labels as a version. An administrator looks at each version before it is used for "
                + "training. You can withdraw it later; a model already trained cannot forget it.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            if let blocked = labels.confirmBlocked {
                BWNotice(text: blocked, kind: .warning)
            } else if let check = model.check {
                Text(check.summary).bwFont(.secondary).foregroundStyle(.bwText)
                ForEach(check.blocks + check.warnings, id: \.self) { line in
                    BWNotice(text: line, kind: check.blocks.contains(line) ? .danger : .warning)
                }
                HStack(spacing: BWSpace.m) {
                    Button("Check again") { Task { await model.runCheck() } }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    Button("Confirm") { asksToConfirm = true }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                        .disabled(!check.canConfirm)
                }
            } else {
                Button("Check before confirming") { Task { await model.runCheck() } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
            if let message = model.message {
                Text(message).bwFont(.small).foregroundStyle(.bwText)
            }
        }
        .disabled(model.isBusy)
        .onChange(of: labels.stamp) { model.reset() }
        .confirmationDialog(
            "Confirm these labels as a version? You can withdraw it later; a model already trained cannot forget it.",
            isPresented: $asksToConfirm, titleVisibility: .visible
        ) {
            Button("Confirm") { Task { await confirm() } }
            Button("Cancel", role: .cancel) {}
        }
    }

    /// Confirms, then reads the page again either way (a confirm whose answer was lost may have been taken). The answer
    /// is shown by the labels model, so it stays when the editor is rebuilt for the project's new state.
    private func confirm() async {
        let version = await model.confirm(stamp: labels.stamp)
        let message = model.message
        await changed()
        labels.showConfirmAnswer(message, taken: version != nil)
    }
}
