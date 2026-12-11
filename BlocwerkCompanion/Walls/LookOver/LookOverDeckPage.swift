import SwiftUI

/// "Look over the wall": the findings the last updates left, one at a time, answered here; Undo of the last answer while
/// it changed nothing on the wall; and Finish, asked first.
struct LookOverDeckPage: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(\.dismiss) private var dismiss
    @State private var model: LookOverDeckModel
    @State private var asksFinish = false

    init(wallId: UUID) {
        self.wallId = wallId
        _model = State(initialValue: LookOverDeckModel(wallId: wallId))
    }

    var body: some View {
        NavigationStack {
            BWPage {
                BWPageTitle("Look over the wall")
                if let failure = model.failure {
                    BWNotice(text: failure, kind: .danger)
                }
                if model.isFinished {
                    BWNotice(text: "The look-over is finished.", kind: .success)
                } else if let deck = model.deck {
                    content(deck)
                } else if model.failure == nil {
                    BWLoadingText()
                }
            }
            .disabled(model.isBusy)
            .refreshable { await model.load(client) }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
        .accessibilityAction(.escape) { dismiss() }
        .task { await model.load(client) }
        .confirmationDialog(LookOverCardCopy.finishLabel(open: model.openCount), isPresented: $asksFinish, titleVisibility: .visible) {
            Button(LookOverCardCopy.finishLabel(open: model.openCount)) { Task { await model.finish(client: client) } }
        } message: {
            Text(LookOverCardCopy.finishQuestion(open: model.openCount))
        }
    }

    @ViewBuilder
    private func content(_ deck: LookOverDeck) -> some View {
        let chips = deck.chips
        if chips.count > 1 {
            ScrollView(.horizontal) {
                HStack(spacing: BWSpace.s) {
                    ReviewFilterChip(title: "All", count: "\(deck.open.count)", isSelected: deck.chip == nil) { model.show(chip: nil) }
                    ForEach(chips, id: \.title) { chip in
                        ReviewFilterChip(title: chip.title, count: "\(chip.count)", isSelected: deck.chip == chip.title) { model.show(chip: chip.title) }
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        if let finding = model.current {
            LookOverFindingCard(
                finding: finding, wallId: wallId, client: client, canSkip: deck.queue.count > 1, webURL: webURL,
                answer: { kind in Task { await model.answer(finding, kind, client: client) } }, skip: model.skip)
                .id(finding.id)
        } else {
            Text(LookOverCardCopy.nothingOpen(filtered: deck.chip != nil)).bwFont(.body).foregroundStyle(.bwTextSecondary)
        }
        if let last = model.lastAnswered {
            HStack {
                Text("Last answer: \(LookOverCardCopy.answered(last))").bwFont(.small).foregroundStyle(.bwTextSecondary)
                Spacer(minLength: BWSpace.s)
                if last.details.canUndo {
                    Button("Undo") { Task { await model.undo(last, client: client) } }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            }
        }
        if model.openCount == 0 {
            Button(LookOverCardCopy.finishLabel(open: 0)) { asksFinish = true }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        } else {
            Button(LookOverCardCopy.finishLabel(open: model.openCount)) { asksFinish = true }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
    }

    private var webURL: URL? {
        instances.pageURL("/walls/\(WallPaths.id(wallId))/look-over")
    }

    private var client: APIClient? {
        #if DEBUG
        if DebugLaunch.usesWallFixtures {
            return FixtureLookOverProtocol.client()
        }
        #endif
        return instances.client
    }
}
