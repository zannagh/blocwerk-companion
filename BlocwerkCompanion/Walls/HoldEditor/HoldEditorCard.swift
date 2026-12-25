import SwiftUI

/// The picked hold: its cut-out, what it is, and what can be done with it. "More" shows its fields.
struct HoldEditorCard: View {
    let hold: EditedHold
    let session: HoldEditorSession
    let photo: UIImage

    @Environment(\.dynamicTypeSize) private var textSize

    private var model: HoldEditorModel {
        session.model
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            header
            if model.marked.contains(hold.id) {
                Text(HoldEditorText.review(hold.boulders(in: model.uses))).bwFont(.small).foregroundStyle(.bwTextSecondary)
            } else if model.unmarked.contains(hold.id) {
                Text(HoldEditorText.markTakenBack).bwFont(.small).foregroundStyle(.bwTextSecondary)
            } else if model.isMarkFixed(hold.id) {
                Text(HoldEditorText.markFixed).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            if hold.colorStillProposed || session.isSuggesting {
                HoldColourRow(hold: hold, session: session, isLargeText: isLargeText)
            }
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
                if let about {
                    Text(about).bwFont(.small).foregroundStyle(.bwTextSecondary)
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

    private var isLargeText: Bool {
        textSize >= .xxLarge
    }

    private var about: String? {
        HoldEditorText.about(
            hold, uses: hold.uses(in: model.uses), isMarked: model.marked.contains(hold.id),
            isTakenBack: model.unmarked.contains(hold.id), on: model.base(of: hold))
    }

    /// One row; two from the large text sizes on.
    private var actions: some View {
        let columns = isLargeText ? 2 : hold.isNew ? 3 : 4
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: BWSpace.m), count: columns), spacing: BWSpace.m) {
            Button("Shape") { session.choose(.shape) }
                .buttonStyle(HoldCardButtonStyle())
            if !hold.isNew {
                let isMarked = model.isShownMarked(hold.id)
                Button("Changed") { session.pressCard(hold.id) { model.toggleMarked(hold.id) } }
                    .buttonStyle(HoldCardButtonStyle(isOn: isMarked))
                    .accessibilityAddTraits(isMarked ? .isSelected : [])
                    .disabled(model.isMarkFixed(hold.id))
            }
            Button("Remove", role: .destructive) { session.pressCard(hold.id) { session.askToRemove(hold.id) } }
                .buttonStyle(HoldCardButtonStyle(isDanger: true))
            Button(session.showsMore ? "Less" : "More") { session.showsMore.toggle() }
                .buttonStyle(HoldCardButtonStyle())
        }
    }
}
