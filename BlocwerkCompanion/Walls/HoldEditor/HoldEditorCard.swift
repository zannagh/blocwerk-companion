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
            if let markText {
                Text(markText).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            if hold.colorStillProposed || session.isSuggesting {
                HoldColourRow(hold: hold, session: session, isLargeText: isLargeText)
            }
            HoldRightRow(hold: hold, session: session)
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
        let count = model.offers.boulders ? hold.uses(in: model.uses) : nil
        let words = HoldEditorText.about(hold, uses: count, mark: model.mark(of: hold), on: model.base(of: hold))
        let parts = [words, session.labels?.detection(of: hold.id)].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var markText: String? {
        switch model.mark(of: hold) {
        case .new: HoldEditorText.review(hold.boulders(in: model.uses))
        case .takenBack: HoldEditorText.takenBack
        case .none, .saved: nil
        }
    }

    /// One row; two from the large text sizes on.
    private var actions: some View {
        let canMark = model.offers.marks && !hold.isNew
        let columns = isLargeText ? 2 : canMark ? 4 : 3
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: BWSpace.m), count: columns), spacing: BWSpace.m) {
            Button("Shape") { session.choose(.shape) }
                .buttonStyle(HoldCardButtonStyle())
            if canMark {
                let isMarked = model.isMarked(hold)
                Button("Changed") { session.pressCard(hold.id) { model.toggleMarked(hold.id) } }
                    .buttonStyle(HoldCardButtonStyle(isOn: isMarked))
                    .accessibilityAddTraits(isMarked ? .isSelected : [])
            }
            Button("Remove", role: .destructive) { session.pressCard(hold.id) { session.askToRemove(hold.id) } }
                .buttonStyle(HoldCardButtonStyle(isDanger: true))
            Button(session.showsMore ? "Less" : "More") { session.showsMore.toggle() }
                .buttonStyle(HoldCardButtonStyle())
        }
    }
}
