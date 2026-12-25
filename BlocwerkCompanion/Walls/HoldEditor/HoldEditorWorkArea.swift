import SwiftUI

/// Between the top bar and the options: the photo, with what is to be said at the top and the floating buttons, the
/// merge or split under way and the picked hold's card at the bottom.
struct HoldEditorWorkArea: View {
    /// The floating buttons and the room around them.
    private static let floatingHeight: CGFloat = 2 * 48 + 2 * BWSpace.m

    let wallId: UUID
    let sha: String?
    let session: HoldEditorSession

    /// The cards' full height; they scroll when the stage has less for them.
    @State private var cardHeight: CGFloat = 0
    @State private var highlightHeight: CGFloat = 0
    @State private var showsLayers = false

    private var model: HoldEditorModel {
        session.model
    }

    /// The merge or split under way, or its undo.
    private var tools: HoldToolsModel? {
        session.tools.flatMap { $0.showsPanel ? $0 : nil }
    }

    private var carded: EditedHold? {
        session.carded
    }

    var body: some View {
        WallPhoto(wallId: wallId, sha: sha, widths: WallPhotoWidths.zoomed + WallPhotoWidths.card) { photo in
            GeometryReader { geo in
                let covered = tools != nil || carded != nil ? min(cardHeight, cardRoom(in: geo.size.height)) : 0
                HoldStage(session: session, photo: photo, state: state(covered: covered))
                    .overlay(alignment: .top) { top }
                    .overlay(alignment: .bottom) { dock(photo, height: covered) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        // Every way of answering a hold shows here; one given during a drag or a save waits for its end.
        .onChange(of: session.proposedHolds) { goOn() }
        .onChange(of: session.isEditUnderWay) { goOn() }
    }

    private func goOn() {
        if session.goOn() {
            HoldHighlightBar.announce(session)
        }
    }

    /// Under a highlight a tall card must not push the floating buttons over the walk.
    private func cardRoom(in height: CGFloat) -> CGFloat {
        let most = height * 0.75
        guard session.isHighlighting else {
            return most
        }
        return min(most, max(height - highlightHeight - Self.floatingHeight, height * 0.35))
    }

    private func state(covered: CGFloat) -> HoldStageState {
        let shown = session.shownHolds
        return HoldStageState(
            holds: shown, selectedId: model.selectedId, marked: model.marked, showsOutlines: session.layers.outlines,
            showsNames: session.layers.names, lit: session.lit, numbers: session.numbers,
            isEditingPicked: model.isEditingSelected,
            unsaved: session.lit == nil ? [] : session.unsaved,
            toolStep: session.tools?.step ?? .idle, showsPoints: session.isShaping, outlineTool: session.outlineTool,
            brushPreview: session.isSizingBrush ? session.brushRadius : nil, pickedPoint: session.pickedPoint,
            followsSelection: session.tool.keepsSelection,
            wholePhotoRequests: session.wholePhotoRequests, obscuredTop: session.isHighlighting ? highlightHeight : 0,
            obscuredBottom: covered,
            label: session.tool == .add ? "Panel photo: tap where the new hold is" : "Panel photo with \(shown.count) holds")
    }

    private var top: some View {
        VStack(spacing: 0) {
            if session.isHighlighting {
                HoldHighlightBar(session: session)
                    .onGeometryChange(for: CGFloat.self, of: \.size.height) { highlightHeight = $0 }
            }
            notices
        }
    }

    private var notices: some View {
        VStack(spacing: BWSpace.s) {
            if let failure = model.failure {
                Button { model.failure = nil } label: { BWNotice(text: failure, kind: .danger) }
            }
            if let notice = model.notice {
                Button { model.notice = nil } label: { BWNotice(text: notice, kind: HoldEditorText.isSaved(notice) ? .success : .info) }
            }
            if model.selectionGone {
                BWNotice(text: HoldEditorText.selectionGone, kind: .info)
            }
        }
        .buttonStyle(.plain)
        .padding(BWSpace.m)
    }

    private func dock(_ photo: UIImage, height: CGFloat) -> some View {
        VStack(alignment: .trailing, spacing: BWSpace.m) {
            floatingButtons.padding(.horizontal, BWSpace.m)
            if tools != nil || carded != nil {
                ScrollView {
                    cards(photo)
                        .onGeometryChange(for: CGFloat.self, of: \.size.height) { cardHeight = $0 }
                }
                .scrollBounceBehavior(.basedOnSize)
                // Under "Suggested colours" each hold's card rests at its bottom end: the colour and the actions are seen.
                .defaultScrollAnchor(session.isSuggesting && !session.showsMore ? .bottom : nil)
                .id(session.isSuggesting ? carded?.id : nil)
                .frame(height: height)
                .background(.bwBgSurface)
                .clipShape(.rect(topLeadingRadius: BWRadius.card, topTrailingRadius: BWRadius.card))
            }
        }
        // Without a card the buttons still sit at the right, clear of the bottom edge.
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.bottom, height > 0 ? 0 : BWSpace.m)
    }

    private var floatingButtons: some View {
        VStack(spacing: BWSpace.m) {
            floatingButton("Whole photo", "viewfinder") { session.showWholePhoto() }
            HoldLayersButton(session: session) { showsLayers = true }
        }
        .sheet(isPresented: $showsLayers) {
            HoldEditorLayersSheet(session: session)
        }
    }

    private func floatingButton(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 48, height: 48)
                .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private func cards(_ photo: UIImage) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            if let tools {
                HoldToolsPanel(tools: tools, hasUnsavedChanges: model.hasChanges) { await session.toolMadeChange() }
            }
            if let carded {
                HoldEditorCard(hold: carded, session: session, photo: photo)
            }
        }
        .padding(BWSpace.xl)
    }
}
