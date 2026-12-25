import SwiftUI

/// "Boulders should use the new hold", asked per boulder as on the web: yes for all of them at first. A boulder
/// answered no becomes historic with the old hold.
struct LookOverNewHoldSheet: View {
    let finding: LookOverFinding
    let wallId: UUID
    let client: APIClient?
    /// Nil when every boulder moves, else those that do, in the order shown.
    let confirm: ([UUID]?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var declined: Set<UUID> = []

    var body: some View {
        BWPage {
            Text(LookOverCardCopy.button(finding, .useNewHold))
                .bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: BWSpace.s) {
                picture(.old, caption: "Old hold")
                picture(.new, caption: "New hold")
            }
            Text(LookOverCardCopy.newHoldQuestion(finding, declined: declined.count)).bwFont(.small).foregroundStyle(.bwText)
            Text(LookOverCardCopy.perBoulderQuestion).bwFont(.button).foregroundStyle(.bwTextHeading)
            ForEach(finding.boulders, id: \.id) { boulder in
                row(boulder)
            }
            if let line = LookOverCardCopy.retiredLine(finding.boulders.filter { declined.contains($0.id) }.map(\.name)) {
                Text(line).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            Button(LookOverCardCopy.newHoldConfirm(boulders: finding.boulders.count, declined: declined.count)) {
                let kept = finding.boulders.map(\.id).filter { !declined.contains($0) }
                dismiss()
                confirm(declined.isEmpty ? nil : kept)
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            Button("Cancel") { dismiss() }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
    }

    private func picture(_ view: UpdateCropView, caption: String) -> some View {
        ReviewCropImage(
            path: APIClient.lookOverPicturePath(wallId, findingId: finding.id, view: view), client: client, caption: caption)
    }

    private func row(_ boulder: LookOverFindingBoulder) -> some View {
        AdaptiveRow {
            Text(boulder.name).bwFont(.body).foregroundStyle(.bwTextHeading)
                .frame(maxWidth: .infinity, alignment: .leading)
            Picker(boulder.name, selection: isYes(boulder.id)) {
                Text("Yes").tag(true)
                Text("No").tag(false)
            }
            .pickerStyle(.segmented)
            .fixedSize()
            .accessibilityIdentifier("newhold-\(boulder.name)")
        }
    }

    private func isYes(_ id: UUID) -> Binding<Bool> {
        Binding(
            get: { !declined.contains(id) },
            set: { yes in
                if yes {
                    declined.remove(id)
                } else {
                    declined.insert(id)
                }
            })
    }
}
