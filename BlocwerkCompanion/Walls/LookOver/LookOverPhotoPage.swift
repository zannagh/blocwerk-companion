import SwiftUI

/// The holds the update could not find, one after the other on the photo of their panel: tap the hold it is or the wall
/// where it is now, or say that it is still there or gone.
struct LookOverPhotoPage: View {
    let fromList: Bool
    let client: APIClient?
    let webURL: URL?

    @Environment(\.wallDataSource) private var source
    @Environment(\.dismiss) private var dismiss
    @State private var model: LookOverPhotoModel
    @State private var cardHeight: CGFloat = 0
    @State private var answersHeight: CGFloat = 0

    init(deck: LookOverDeckModel, start: LookOverFinding, scope: LookOverScope, fromList: Bool, client: APIClient?, webURL: URL?) {
        self.fromList = fromList
        self.client = client
        self.webURL = webURL
        _model = State(initialValue: LookOverPhotoModel(deck: deck, start: start, scope: scope))
    }

    var body: some View {
        GeometryReader { screen in
            VStack(spacing: 0) {
                topBar
                notices
                if let finding = model.current {
                    LookOverHuggingScroll(limit: screen.size.height * 0.25) {
                        LookOverPhotoHeader(finding: finding, wallId: model.deck.wallId, client: client)
                            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    }
                    work(finding, height: screen.size.height)
                } else {
                    Text(LookOverCardCopy.allPointedAt).bwFont(.body).foregroundStyle(.bwTextSecondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .background(.bwBg)
        .accessibilityAction(.escape) { dismiss() }
        .onChange(of: model.deck.readings) { model.follow() }
        .task(id: wanted) {
            if let panelId = model.current?.panelId {
                await model.read(panelId, client: client, photo: photo)
            }
        }
    }

    /// Changes with the panel asked about and with each reading of the findings.
    private var wanted: String {
        "\(model.current?.panelId?.uuidString ?? "")#\(model.deck.readings)"
    }

    private var topBar: some View {
        ZStack {
            if model.current != nil {
                Text("\(model.walk.number) of \(model.walk.total)").bwFont(.button).foregroundStyle(.bwTextHeading)
            }
            HStack {
                Button(fromList ? "List" : "Close") { dismiss() }
                    .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                    .accessibilityIdentifier("photo-close")
                Spacer()
                Button("Skip") { model.skip() }
                    .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                    .disabled(!model.walk.canSkip || model.deck.isBusy)
            }
            .bwFont(.button)
            .tint(.bwAccent)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, BWSpace.xl)
    }

    @ViewBuilder
    private var notices: some View {
        if let failure = model.deck.failure {
            VStack(alignment: .leading, spacing: BWSpace.s) {
                BWNotice(text: model.deck.isStale ? LookOverCardCopy.unknownHere : failure, kind: .danger)
                if model.deck.isStale {
                    Button("Read again") { Task { await model.deck.load(client) } }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            }
            .padding(.horizontal, BWSpace.xl)
        }
    }

    /// The photo and the answers under it; the question comes up over both.
    private func work(_ finding: LookOverFinding, height: CGFloat) -> some View {
        let card = asked(finding)
        return VStack(spacing: 0) {
            LookOverPhotoArea(
                model: model, finding: finding, obscuredBottom: card == nil ? 0 : max(cardHeight - answersHeight, 0), webURL: webURL,
                readAgain: { Task { await model.deck.load(client) } })
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            LookOverHuggingScroll(limit: height * 0.35) {
                LookOverPhotoAnswers(finding: finding, isPending: model.deck.isPending) { answer(finding, $0) }
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .disabled(!model.canAnswer)
                    .id(finding.id)
            }
            .background(.bwBgSurface)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { answersHeight = $0 }
        }
        .overlay(alignment: .bottom) {
            if let card {
                LookOverAskCard(
                    finding: finding, place: card.place, cut: card.cut, wallId: model.deck.wallId, client: client,
                    isEnabled: model.canAnswer, cancel: model.cancel,
                    confirm: { answer(finding, card.place.answer, place: card.place) })
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { cardHeight = $0 }
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    .frame(maxHeight: height * 0.55, alignment: .bottom)
            }
        }
    }

    /// What the question is about, once something is tapped on a photo that is there.
    private func asked(_ finding: LookOverFinding) -> (place: LookOverPlace, cut: UIImage)? {
        guard let place = model.place, let marked = model.marked(finding), case .shown(let photo)? = finding.panelId.flatMap({ model.panels[$0] })
        else {
            return nil
        }
        return (place, LookOverCut.image(of: marked, on: photo))
    }

    private func answer(_ finding: LookOverFinding, _ kind: LookOverAnswerKind, place: LookOverPlace? = nil) {
        Task {
            if await model.answer(finding, kind, place: place, client: client) {
                dismiss()
            }
        }
    }

    /// The panel's photo, as the hold editor gets it: the wall says which one the panel has.
    private func photo(_ panelId: UUID) async -> UIImage? {
        #if DEBUG
        if DebugLaunch.usesWallFixtures {
            return FixtureLookOverPhoto.image
        }
        #endif
        guard let source, let data = try? await source.wall(model.deck.wallId),
              let sha = WallPanelGrid(wall: data.wall, holds: data.holds).panels.first(where: { $0.id == panelId })?.sha,
              WallPaths.isSha(sha)
        else {
            return nil
        }
        return await WallImageCache.shared.image(
            wallId: model.deck.wallId, sha: sha, widths: WallPhotoWidths.zoomed + WallPhotoWidths.card, source: source)?.image
    }
}
