import SwiftUI

/// The picked hold: its cut-out, what it is, and what can be done with it. "More" shows its fields.
struct HoldEditorCard: View {
    let hold: EditedHold
    let session: HoldEditorSession
    let photo: UIImage

    private var model: HoldEditorModel {
        session.model
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            header
            actions
            if session.showsMore {
                HoldEditorFields(hold: hold, session: session)
            }
        }
    }

    private var header: some View {
        HStack(spacing: BWSpace.l) {
            HoldCutOut(hold: hold, photo: photo)
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                Text(HoldEditorText.name(hold)).bwFont(.secondary).foregroundStyle(.bwTextHeading)
                if hold.name != nil {
                    Text(HoldEditorText.title(hold)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                if hold.colorStillProposed {
                    Text("Colour proposed").bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer()
            Button { model.selectedId = nil } label: {
                Image(systemName: "xmark").frame(minWidth: 44, minHeight: 44).contentShape(.rect)
            }
            .foregroundStyle(.bwTextSecondary)
            .accessibilityLabel("Let go of this hold")
        }
    }

    private var actions: some View {
        FlowRow(spacing: BWSpace.m) {
            Button("Shape") { session.choose(.shape) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
            if !hold.isNew {
                let isMarked = model.marked.contains(hold.id)
                Button("Changed", systemImage: isMarked ? "checkmark" : "exclamationmark.arrow.circlepath") {
                    model.toggleMarked(hold.id)
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityAddTraits(isMarked ? .isSelected : [])
            }
            Button("Remove", role: .destructive) { model.delete(hold.id) }
                .buttonStyle(BWDangerButtonStyle(compact: true))
            Button(session.showsMore ? "Less" : "More") { session.showsMore.toggle() }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }
}
