import SwiftUI

/// "Confirm", as the web's panel: why it is blocked, or "Check before confirming", the counts and warnings, then
/// Confirm. A confirmed version is read back into the project page.
struct TrainingConfirmPanel: View {
    let labels: TrainingLabelModel
    let confirmed: () async -> Void

    @State private var model: TrainingConfirmModel

    init(labels: TrainingLabelModel, confirmed: @escaping () async -> Void) {
        self.labels = labels
        self.confirmed = confirmed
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
                    Button("Confirm") { Task { await confirm() } }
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
    }

    private func confirm() async {
        if await model.confirm(stamp: labels.stamp) != nil {
            await confirmed()
        }
    }
}
