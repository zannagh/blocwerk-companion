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
            if hold.colorStillProposed, isLargeText {
                keepColour("Keep proposed colour")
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
                if hold.colorStillProposed, !isLargeText {
                    Text("Colour proposed").bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer()
            if hold.colorStillProposed, !isLargeText {
                keepColour("Keep").fixedSize()
            }
            Button { model.selectedId = nil } label: {
                Image(systemName: "xmark").frame(minWidth: 44, minHeight: 44).contentShape(.rect)
            }
            .foregroundStyle(.bwTextSecondary)
            .accessibilityLabel("Let go of this hold")
        }
    }

    /// The proposed colour is right: it is saved as the hold's own. Beside the text, so that the card stays as high; from
    /// the large text sizes on a row that also says what "Colour proposed" would.
    private func keepColour(_ title: String) -> some View {
        Button(title) { session.paintHold(hold.id, hold.color) }
            .buttonStyle(HoldCardButtonStyle())
            .accessibilityLabel("Keep proposed colour")
    }

    private var isLargeText: Bool {
        textSize >= .xxLarge
    }

    /// What a named hold is, and how many boulders use the hold.
    private var about: String? {
        let parts = [hold.name == nil ? nil : HoldEditorText.title(hold), model.uses?.of(hold.id).map(HoldEditorText.uses)]
        let known = parts.compactMap(\.self)
        return known.isEmpty ? nil : known.joined(separator: " · ")
    }

    /// One row; two from the large text sizes on.
    private var actions: some View {
        let columns = isLargeText ? 2 : hold.isNew ? 3 : 4
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: BWSpace.m), count: columns), spacing: BWSpace.m) {
            Button("Shape") { session.choose(.shape) }
                .buttonStyle(HoldCardButtonStyle())
            if !hold.isNew {
                let isMarked = model.marked.contains(hold.id)
                Button("Changed") { model.toggleMarked(hold.id) }
                    .buttonStyle(HoldCardButtonStyle(isOn: isMarked))
                    .accessibilityAddTraits(isMarked ? .isSelected : [])
            }
            Button("Remove", role: .destructive) { model.delete(hold.id) }
                .buttonStyle(HoldCardButtonStyle(isDanger: true))
            Button(session.showsMore ? "Less" : "More") { session.showsMore.toggle() }
                .buttonStyle(HoldCardButtonStyle())
        }
    }
}
