import SwiftUI

/// The confirmed versions, with "Edit labels" and "Withdraw", as the web's versions panel. Nothing shows before the
/// first version.
struct TrainingVersionsSection: View {
    let model: WallTrainingProjectModel

    @State private var asksToWithdraw = false

    var body: some View {
        if !model.versions.isEmpty {
            BWCard(title: "Versions") {
                ForEach(model.versions) { version in
                    VStack(alignment: .leading, spacing: BWSpace.xs) {
                        Text("Version \(version.version), confirmed \(version.confirmedAt.formatted(date: .numeric, time: .shortened))")
                            .bwFont(.secondary)
                            .foregroundStyle(.bwText)
                        Text(version.status(among: model.versions)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                        if let reason = version.reasonText {
                            Text(reason).bwFont(.small).foregroundStyle(.bwText)
                        }
                    }
                }
                if model.project?.isWithdrawn == true {
                    Text(TrainingText.withdrawn).bwFont(.small).foregroundStyle(.bwTextSecondary)
                } else {
                    // Under each other where large text would break a button's word.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: BWSpace.m) { buttons }
                        VStack(alignment: .leading, spacing: BWSpace.m) { buttons }
                    }
                }
            }
            .confirmationDialog(TrainingText.withdrawQuestion, isPresented: $asksToWithdraw, titleVisibility: .visible) {
                Button("Yes, withdraw", role: .destructive) { Task { await model.withdraw() } }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if model.canEditAgain {
            Button("Edit labels") { Task { await model.editAgain() } }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
        Button("Withdraw", role: .destructive) { asksToWithdraw = true }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
    }
}
