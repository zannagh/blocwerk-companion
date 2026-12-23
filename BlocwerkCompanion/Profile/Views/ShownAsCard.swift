import SwiftUI

/// The web's question "what do others see of you" with three answers, once for public walls and once for gyms.
struct ShownAsCard: View {
    /// The answer that holds, as the instance said.
    let holding: ShownAs
    let card: ShownAsModel
    let model: ProfileViewModel

    @State private var showsStaysTheSame = false

    private var text: ShownAsText { card.place.text }
    private var marked: ShownAs { card.picked ?? holding }

    var body: some View {
        BWCard(title: text.title) {
            Text(text.question)
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
            VStack(alignment: .leading, spacing: BWSpace.m) {
                ForEach(ShownAs.allCases) { answer in
                    row(answer)
                }
            }
            change
            FieldError(text: model.errors[card.place.field])
            staysTheSame
        }
        .onChange(of: card.isSaved) { _, saved in
            if saved {
                AccessibilityNotification.Announcement("Saved.").post()
            }
        }
        .onChange(of: model.errors[card.place.field]) { _, error in
            if let error {
                AccessibilityNotification.Announcement(error).post()
            }
        }
    }

    private func row(_ answer: ShownAs) -> some View {
        let refused = card.isRefused(answer, holding: holding)
        return ShownAsRow(
            title: answer.title, detail: refused ? text.madeUpRefused : text.meaning(answer),
            isMarked: answer == marked
        ) {
            card.pick(answer, through: model)
        }
        .disabled(refused || card.isSaving)
    }

    @ViewBuilder
    private var change: some View {
        if marked != holding {
            BWNotice(text: text.consequence(marked), kind: marked == .name ? .warning : .info)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { buttons }
                VStack(alignment: .leading, spacing: BWSpace.m) { buttons }
            }
            .disabled(card.isSaving)
        } else if card.isSaved {
            Text("Saved.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }

    @ViewBuilder
    private var buttons: some View {
        Button("Save") { Task { await card.save(through: model) } }
            .buttonStyle(BWPrimaryButtonStyle())
        Button("Cancel") { card.cancel(through: model) }
            .buttonStyle(BWSecondaryButtonStyle())
    }

    private var staysTheSame: some View {
        DisclosureGroup(isExpanded: $showsStaysTheSame) {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                ForEach(text.staysTheSame, id: \.self) { line in
                    Text(line)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .bwFont(.small)
            .foregroundStyle(.bwTextSecondary)
        } label: {
            Text("What stays the same")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.leading)
                .frame(minHeight: 44)
        }
        .tint(.bwTextSecondary)
    }
}
