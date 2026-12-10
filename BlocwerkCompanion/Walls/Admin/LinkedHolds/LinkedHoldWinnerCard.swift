import SwiftUI

/// The wall setting "Panel that wins for linked holds", as on the web's wall settings. Wall admins only.
struct LinkedHoldWinnerCard: View {
    @Environment(\.wallAdmin) private var service
    @State private var model: LinkedHoldWinnerModel

    init(wallId: UUID) {
        _model = State(initialValue: LinkedHoldWinnerModel(wallId: wallId))
    }

    var body: some View {
        BWCard(title: "Linked holds") {
            VStack(alignment: .leading, spacing: BWSpace.l) {
                Text("Holds linked across panels are the same hold on the wall, so they share colour, material, hand or "
                    + "foot, grip type, kickboard mark and name. Where two copies were set to different values, one panel's "
                    + "value is kept.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                if let setting = model.setting {
                    content(setting)
                } else if model.failure == nil {
                    BWLoadingText()
                }
                if let failure = model.failure {
                    BWNotice(text: failure, kind: .danger)
                } else if model.isSaved {
                    BWNotice(text: "Saved.", kind: .success)
                }
            }
        }
        .disabled(model.isBusy)
        .task { await model.load(service) }
    }

    @ViewBuilder
    private func content(_ setting: LinkedHoldWinner) -> some View {
        if setting.panels.count > 1 {
            HStack(spacing: BWSpace.m) {
                Text("Panel that wins for linked holds").bwFont(.secondary).foregroundStyle(.bwText)
                Spacer()
                Menu(setting.currentLabel) {
                    Button(setting.defaultLabel) { choose(nil) }
                    ForEach(setting.panels, id: \.self) { panel in
                        Button(setting.label(panel)) { choose(panel.cell) }
                    }
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
            Text("Choosing a panel changes no hold right away. It applies the next time linked holds are brought in line: "
                + "when holds are linked or merged, or a panel photo or wall update is applied.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        } else {
            Text("This wall has fewer than two panels, so there is nothing to choose.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if setting.isStored {
                Text("A choice from before is still stored.").bwFont(.small).foregroundStyle(.bwTextSecondary)
                Button("Use the default") { choose(nil) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }

    private func choose(_ cell: LinkedHoldWinner.Cell?) {
        Task { await model.choose(cell, service) }
    }
}
