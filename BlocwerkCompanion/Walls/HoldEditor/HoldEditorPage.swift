import SwiftUI

/// "Edit holds" for the wall's hold editors, full screen, one panel photo at a time as on the web: pick a tool, change
/// holds, then save the panel's changes together. Leaving or switching photos with unsaved changes asks first.
struct HoldEditorPage: View {
    let wallId: UUID
    /// The photo to open first; the wall's first one without it, or when it cannot be edited.
    var startPanelId: UUID?

    @Environment(\.wallDataSource) private var dataSource
    @Environment(InstanceStore.self) private var instances
    @State private var panels: [WallPanel] = []
    @State private var data: WallData?
    @State private var session: HoldEditorSession?
    @State private var asksToSwitch: WallPanel?
    @State private var failure: String?
    @State private var asksToLeave = false
    /// Where "Discard & leave" goes: back (nil), or what the top bar's Blocwerk asked for.
    @State private var leaving: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.pushWallRoute) private var push
    /// "Link holds across panels" was opened from here.
    @State private var isLinking = false
    @Environment(TabBarState.self) private var bar: TabBarState?
    @State private var cropping: WallPanel?
    /// A crop or its undo was saved while the crop sheet was open: the panel reopens when it closes.
    @State private var cropChanged = false
    @State private var redetecting: WallPanel?
    /// Whether the instance has re-detect switched on; nil until it said so, and then the menu does not offer it.
    @State private var offersRedetect: Bool?
    /// Holds that are one on two photos; nil until the instance said so.
    @State private var linkPairs: [[UUID]]?
    /// The boulders may use other holds than `data` says: another photo's holds were cut, joined or detected again.
    @State private var isUsesOld = false
    /// The first read of the wall and its links is over.
    @State private var hasFacts = false
    /// Wall admins crop panel photos, as on the web.
    @State private var isAdmin = false
    /// This page's token for the shared swipe-back guard: leaving clears only the guard it set.
    @State private var guardToken = UUID()
    @State private var croppedPanels = HoldCroppedPanels()

    private var model: HoldEditorModel? {
        session?.model
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            // The wall could not be read again (after a crop): the photo shown may be the old one.
            if session != nil, let failure {
                Button { self.failure = nil } label: { BWNotice(text: failure, kind: .danger) }
                    .buttonStyle(.plain)
                    .padding(BWSpace.m)
            }
            workArea
            if let session {
                if session.carded == nil {
                    HoldEditorOptionsRow(session: session).disabled(session.isLocked)
                }
                HoldEditorToolBar(session: session).disabled(session.isLocked)
            }
        }
        .background(.bwBg)
        .holdProducts(of: wallId)
        // As with the links: with unsaved edits the editor is not left, or its question would be hidden behind the boulder.
        .environment(\.openBoulder, session?.mayLeaveForLinks == true ? { push(.boulder(wallId: wallId, boulderId: $0)) } : nil)
        // With unsaved changes, the edge swipe back and the escape gesture ask first.
        .onChange(of: model?.hasChanges ?? false, initial: true) { _, unsaved in
            armGuard(unsaved)
        }
        // A tab switch takes the page off screen and back without a change: the guard is set again when it shows.
        .onAppear {
            bar?.isHidden = true
            armGuard(model?.hasChanges ?? false)
            if isLinking {
                forgetLinks()
            }
        }
        // Off screen (another tab, a pushed page) the swipe back is not this page's; the question for clearing the stack
        // stays until the editor leaves the Walls stack (WallsTab ends it then).
        .onDisappear {
            bar?.isHidden = false
            WallsLeaveGuard.releaseBack(guardToken)
        }
        .accessibilityAction(.escape) {
            leave(then: nil)
        }
        .confirmationDialog(HoldEditorText.leaveQuestion, isPresented: $asksToLeave, titleVisibility: .visible) {
            Button("Discard & leave", role: .destructive) {
                model?.discard()
                // Nothing is unsaved any more: what follows (a wall opened, the stack cleared) is not asked again.
                armGuard(false)
                if let leaving {
                    leaving()
                } else {
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .task(id: dataSource?.cacheIdentity) {
            await loadWall()
            let facts = await dataSource?.facts(wallId)
            isAdmin = facts?.isAdmin ?? false
            linkPairs = facts?.linkPairs ?? linkPairs
            model?.know(uses)
            hasFacts = facts != nil
        }
        .task(id: usesQuestion) {
            await readUsesAgain()
        }
        // Asked until the instance answers, at most once for each photo opened.
        .task(id: model?.panelId) {
            if offersRedetect == nil, let panelId = model?.panelId, let client = instances.client {
                offersRedetect = await client.offersRedetect(wallId, panelId: panelId)
            }
        }
        // Discarded after a save without an answer: the panel is read again, until the instance answers.
        .task(id: model?.needsReading) {
            while let session, model?.needsReading == true, !Task.isCancelled {
                let model = session.model
                await model.readAgain { session.isToolBusy }
                try? await Task.sleep(for: .seconds(model.needsReading ? 10 : 0))
            }
        }
        // An applied re-detect changed the panel's holds: they are read again when the review closes.
        .sheet(item: $redetecting, onDismiss: { _ = session?.readAfterRedetect() }) { panel in
            if let panelId = panel.id, let client = instances.client {
                RedetectSheet(wallId: wallId, panelId: panelId, sha: panel.sha, client: client)
            }
        }
        // However the crop sheet closes, a crop or undo saved in it reopens the panel on its new photo.
        .sheet(item: $cropping, onDismiss: reopenAfterCrop) { panel in
            if let panelId = panel.id, let client = instances.client, let model {
                PanelCropSheet(wallId: wallId, panelId: panelId, sha: panel.sha, holds: model.holds, client: client) {
                    cropChanged = true
                }
            }
        }
        .confirmationDialog(HoldEditorText.switchQuestion, isPresented: Binding(
            get: { asksToSwitch != nil }, set: { if !$0 { asksToSwitch = nil } }), titleVisibility: .visible) {
            Button("Discard & switch", role: .destructive) {
                if let panel = asksToSwitch {
                    open(panel)
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var topBar: some View {
        let isLive = instances.client != nil && !DebugLaunch.usesWallFixtures
        let panel = panels.first { $0.id == model?.panelId }
        return HoldEditorTopBar(
            session: session, panels: panels, close: { leave(then: nil) },
            show: { next in
                if model?.hasChanges == true {
                    asksToSwitch = next
                } else {
                    open(next)
                }
            },
            crop: isAdmin && isLive ? { cropping = panel } : nil,
            redetect: isLive && offersRedetect == true ? { redetecting = panel } : nil,
            link: HoldEditorSession.offersLinks(photos: panels.count)
                ? { isLinking = true; push(.panelLinks(wallId)) } : nil)
    }

    /// Back from the links: which holds are one may have changed, and what they look like.
    private func forgetLinks() {
        isLinking = false
        linkPairs = nil
        Task { [session] in await session?.readAfterLinks() }
    }

    @ViewBuilder
    private var workArea: some View {
        if let session, let panel = panels.first(where: { $0.id == session.model.panelId }) {
            HoldEditorWorkArea(source: .wall(wallId, sha: panel.sha), session: session)
                .disabled(session.isLocked)
                .overlay(alignment: .top) { HoldUnreadNotice(session: session, reload: { await loadWall() }) }
                // A panel opened anew starts over: its own stage and zoom.
                .id(ObjectIdentifier(session))
        } else {
            Group {
                if let failure {
                    BWNotice(text: failure, kind: .danger).padding(BWSpace.xl)
                } else {
                    BWLoadingText()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// While the panel has unsaved changes, the swipe back and clearing the Walls stack ask first.
    private func armGuard(_ unsaved: Bool) {
        WallsLeaveGuard.armBack(guardToken, unsaved ? { leave(then: nil) } : nil, walls: true)
        WallsLeaveGuard.ask = unsaved ? { then in leave(then: then) } : nil
    }

    /// Leaves the editor (back, or `then`), asking first while the panel has unsaved changes.
    private func leave(then: (() -> Void)?) {
        if model?.hasChanges == true {
            leaving = then
            asksToLeave = true
        } else if let then {
            then()
        } else {
            dismiss()
        }
    }

    private func loadWall() async {
        guard let dataSource else {
            failure = "Sign in to edit holds."
            return
        }
        do {
            let loaded = try await dataSource.wall(wallId)
            let wasSavedCopy = croppedPanels.isSavedCopy
            guard croppedPanels.wallRead(isSavedCopy: loaded.savedAt != nil) else {
                return
            }
            data = loaded
            isUsesOld = false
            failure = nil
            panels = WallPanelGrid(wall: loaded.wall, holds: loaded.holds).panels.filter { $0.id != nil && !$0.isOutdated }
            // A panel opened on the saved copy is opened anew, so that its holds are read after its photo.
            let shown = wasSavedCopy && !croppedPanels.isSavedCopy ? model?.panelId : nil
            if let reopened = panels.first(where: { $0.id == shown }), shown != nil {
                open(reopened)
            } else if session == nil, let first = panels.first(where: { $0.id == startPanelId }) ?? panels.first {
                open(first)
            } else if panels.isEmpty {
                failure = "This wall has no panel photo to edit holds on."
            }
        } catch {
            failure = WallListModel.message(for: error)
        }
    }

    /// After a crop the panel has a new photo: the wall is read again and the panel opened afresh, unless another one was
    /// opened meanwhile.
    private func reopenAfterCrop() {
        guard cropChanged, let cropped = session else {
            return
        }
        cropChanged = false
        croppedPanels.crop(cropped.model.panelId)
        _ = cropped.holdForReopen(isCurrent: { session === cropped }, read: { await loadWall() }, open: {
            if let panel = panels.first(where: { $0.id == cropped.model.panelId }) {
                open(panel)
            }
        })
    }

    private func open(_ panel: WallPanel) {
        guard let panelId = panel.id, let source = holdSource else {
            return
        }
        let tools = DebugLaunch.usesWallFixtures ? nil : instances.client.map { HoldToolsModel(wallId: wallId, client: $0) }
        isUsesOld = isUsesOld || model?.isUsesOld == true
        let next = HoldEditorModel(panelId: panelId, source: source)
        let opened = HoldEditorSession(model: next, tools: tools, after: session)
        opened.croppedPanels = croppedPanels
        session = opened
        next.know(uses)
        opened.readFirst()
    }

    /// Changes whenever the count may have to be read: another photo, boulders that may have changed, "Usage" chosen again.
    private var usesQuestion: [Int] {
        [session.map { ObjectIdentifier($0).hashValue } ?? 0, model?.usesAge ?? 0, session?.usageRequests ?? 0, hasFacts ? 1 : 0]
    }

    /// Where the count is old or could not be made, the wall and its links are read again. A copy saved on the phone is old too.
    private func readUsesAgain() async {
        guard let model, let dataSource, hasFacts, model.uses == nil else {
            return
        }
        let age = model.usesAge
        let loaded = try? await dataSource.wall(wallId)
        let links = await dataSource.facts(wallId).linkPairs
        guard !Task.isCancelled else {
            return
        }
        if let loaded, loaded.savedAt == nil, age == model.usesAge {
            (data, linkPairs, isUsesOld) = (loaded, links, false)
            model.knowAgain(uses, age: age)
        } else {
            model.knowAgain(nil, age: age)
        }
    }

    private var uses: HoldUses? {
        if DebugLaunch.usesWallFixtures, DebugLaunch.hasHoldChanges {
            return isUsesOld ? nil : DebugLaunch.changedUses
        }
        return isUsesOld ? nil : data.flatMap { HoldUses($0, linkPairs: linkPairs, photos: panels.count) }
    }

    private var holdSource: PanelHoldSource? {
        DebugLaunch.usesWallFixtures ? data.map { .fixture($0) } : instances.client.map { .instance($0, wallId: wallId) }
    }
}
