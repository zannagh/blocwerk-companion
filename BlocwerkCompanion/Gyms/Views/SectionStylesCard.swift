import SwiftUI

/// What a gym's boulder is like: the gym's word, what climbers voted beside it, and the reader's vote.
struct SectionStylesCard: View {
    let detail: SectionBoulderDetail
    let model: SectionStylesModel
    /// Puts a saved vote into the boulder.
    let take: (SectionStyleAnswer) -> Void
    /// The same for what the gym shows.
    let takeHidden: (SectionHiddenAnswer) -> Void
    /// Reads the page and the list again.
    let changed: () -> Void

    @State private var isOpen = false

    private var maySay: Bool { detail.maySayStyles == true }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Style")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            if let gym = detail.tags?.gym, !gym.isEmpty {
                GymSaysChips(tags: gym)
            }
            climbers
            if maySay {
                adding
            } else if model.logFirst(detail) {
                note("Log it, then say what it is like.")
            }
            left
            if let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
            if model.mayHide(detail) {
                SectionStylesShown(detail: detail, model: model, setHidden: setHidden)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xl)
        .onChange(of: model.error) { _, error in
            if let error {
                AccessibilityNotification.Announcement(error).post()
            }
        }
    }

    @ViewBuilder
    private var climbers: some View {
        let listed = model.listed(detail)
        title("Climbers voted")
        if listed.isEmpty {
            note("Nothing yet.")
        } else {
            if maySay {
                note("Tap to join in, tap again to leave.")
            }
            FlowRow(spacing: BWSpace.m) {
                ForEach(listed) { said($0) }
            }
        }
    }

    @ViewBuilder
    private func said(_ tag: SectionTag) -> some View {
        let count = model.count(of: tag, in: detail)
        let isMine = model.mine(detail).contains(tag)
        let text = count > 0 ? "\(tag.name) · \(count)" : tag.name
        let spoken = count == 0 ? tag.name : "\(tag.name), \(count) climber\(count == 1 ? "" : "s")"
        if maySay {
            Button { vote(tag) } label: {
                StyleChipFace(text: text, icon: tag.icon, look: isMine ? .mine : .off)
            }
            .buttonStyle(.plain)
            .disabled(model.isBusy || (model.isFull(detail) && !isMine))
            .accessibilityLabel(spoken)
            .accessibilityAddTraits(isMine ? .isSelected : [])
        } else {
            StyleChipFace(text: text, icon: tag.icon)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken)
        }
    }

    @ViewBuilder
    private var adding: some View {
        if model.isFull(detail) {
            note("You have said three. Take one back to say another.")
        }
        Button(isOpen ? "Close" : "Add another") { isOpen.toggle() }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .disabled(model.isBusy)
        if isOpen {
            let offered = model.offered(detail)
            group("Styles", offered.filter(\.isStyle))
            group("Hold types", offered.filter { !$0.isStyle })
        }
    }

    @ViewBuilder
    private func group(_ caption: String, _ tags: [SectionTag]) -> some View {
        if !tags.isEmpty {
            title(caption)
            FlowRow(spacing: BWSpace.m) {
                ForEach(tags) { tag in
                    Button { vote(tag) } label: { StyleChipFace(text: tag.name, icon: tag.icon) }
                        .buttonStyle(.plain)
                        .disabled(model.isBusy || model.isFull(detail))
                        .accessibilityHint(tag.description)
                }
            }
        }
    }

    @ViewBuilder
    private var left: some View {
        let left = model.left(detail)
        if !left.isEmpty {
            note("You said \(left.map(\.name).joined(separator: ", ")).")
            Button("Take it back", action: takeBack)
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .disabled(model.isBusy)
        }
    }

    private func vote(_ tag: SectionTag) {
        Task {
            if await model.toggle(tag, on: detail, take: take) {
                changed()
            }
        }
    }

    private func takeBack() {
        Task {
            if await model.takeBack(on: detail, take: take) {
                changed()
            }
        }
    }

    private func setHidden(_ isHidden: Bool, _ tag: SectionTag) {
        Task {
            if await model.setHidden(isHidden, tag, on: detail, take: takeHidden) {
                changed()
            }
        }
    }

    private func title(_ text: String) -> some View {
        Text(text).bwFont(.overline).foregroundStyle(.bwTextSecondary).accessibilityAddTraits(.isHeader)
    }

    private func note(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}
