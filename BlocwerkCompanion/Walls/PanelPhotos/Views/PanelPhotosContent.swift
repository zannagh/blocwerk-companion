import SwiftUI

/// "Panel photos" for a wall admin: new photos of the wall's panels for an update. After each photo the app asks which
/// panel it is, next to the panels' old photos. `-bwPanelSample question|list` starts with sample photos.
struct PanelPhotosContent: View {
    let model: PanelPhotosModel

    @Environment(\.wallDataSource) private var source
    @Environment(AuthStore.self) private var auth
    @State private var showsCamera = false
    @State private var showsQuestion = false
    @State private var takesAgain = false

    var body: some View {
        BWPage {
            BWPageTitle("Panel photos")
            notices
            if model.access == .someoneElses {
                someoneElses
            } else if model.access == .unreadable {
                unreadable
            } else if model.access == .unknown {
                BWNotice(text: "Photos of this wall are kept on this device, but it is not known whose. Go online once.")
            } else if let plan = model.plan {
                content(plan).disabled(model.isSending)
            } else if model.isLoading {
                BWLoadingText()
            }
        }
        .defaultScrollAnchor(DebugLaunch.panelScrollAnchor)
        .bwTopBar()
        .task(id: auth.panelPhotoOwner) { await load() }
        .task(id: model.draft.sentAt) {
            if let source {
                await model.followSent(PanelUpdateServices.service(for: source, cells: []))
            }
        }
        .onChange(of: model.asked) { askedAgain() }
        .sheet(isPresented: $showsQuestion, onDismiss: questionClosed) { question }
        .fullScreenCover(isPresented: $showsCamera) {
            PanelCamera { image in Task { await taken(image) } }.ignoresSafeArea()
        }
    }

    @ViewBuilder
    private var notices: some View {
        if let failure = model.failure {
            BWNotice(text: failure, kind: .danger)
        }
        if let savedAt = model.savedAt {
            OfflineNotice(savedAt: savedAt)
        }
    }

    private var unreadable: some View {
        BWCard(title: "Photos cannot be read") {
            Text("The list of this wall's photos is damaged or does not say whose they are. Nothing was deleted. To start "
                + "again, delete the photos; this cannot be undone.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            DeleteWaitingPhotosButton(wallName: model.wall?.name) { model.deleteAll(reader: auth.panelPhotoOwner) }
        }
    }

    private var someoneElses: some View {
        BWCard(title: "Another account's photos") {
            Text("Photos of this wall from another account are waiting on this device. Deleting them cannot be undone.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            DeleteWaitingPhotosButton(wallName: model.wall?.name) { model.deleteAll(reader: auth.panelPhotoOwner) }
        }
    }

    @ViewBuilder
    private func content(_ plan: PanelPhotoPlan) -> some View {
        PanelAddCard(model: model, ask: ask, showsCamera: $showsCamera)
        if !model.draft.waiting.isEmpty {
            Button(waitingText, systemImage: "questionmark.circle", action: ask)
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
        if !plan.listed.isEmpty {
            BWCard(title: "Panels") {
                ForEach(plan.listed) { place in
                    PanelPhotoRow(model: model, place: place, ask: ask)
                }
            }
        }
        PanelSendCard(model: model, plan: plan, send: { send() }, deleteAll: { model.deleteAll(reader: auth.panelPhotoOwner) })
        if !model.draft.answers.isEmpty, !plan.livePlaces.isEmpty, let wallName = model.wall?.name {
            PanelStartOverCard(
                wallName: wallName, plan: plan, canSend: model.canSend(plan), sentAt: model.draft.sentAt,
                hasFailed: model.updateFailure?.startedOver ?? false, failure: model.failure) { send(startingOver: true) }
        }
    }

    private var waitingText: String {
        model.draft.waiting.count == 1 ? "Say which panel 1 photo is" : "Say which panel \(model.draft.waiting.count) photos are"
    }

    @ViewBuilder
    private var question: some View {
        if let photo = model.asked {
            PanelQuestionView(model: model, photo: photo, retake: retake)
                // A new question starts at its top.
                .id(photo)
                .environment(\.wallDataSource, source)
        }
    }

    /// Goes on when the page is left; the model is shared, so a page opened again shows this send.
    private func send(startingOver: Bool = false) {
        Task {
            await model.send(source, reader: auth.panelPhotoOwner, startingOver: startingOver) { source, store, cells in
                PanelUpdateSender(service: PanelUpdateServices.service(for: source, cells: cells), store: store)
            }
        }
    }

    private func load() async {
        await model.load(source, reader: auth.panelPhotoOwner)
        if await DebugLaunch.addPanelSamples(to: model, source: source, owner: auth.panelPhotoOwner) {
            ask()
        }
    }

    private func ask() {
        guard model.access == .mine, !model.isSending else {
            return
        }
        Task {
            await model.askNext(source) { showsQuestion = true }
        }
    }

    /// After an answer: the next photo in the same sheet, or the list.
    private func askedAgain() {
        guard showsQuestion, model.asked == nil else {
            return
        }
        if model.draft.waiting.isEmpty || takesAgain {
            showsQuestion = false
        } else {
            ask()
        }
    }

    private func retake() {
        guard model.isReady else {
            return
        }
        takesAgain = PanelCamera.isAvailable
        model.dropAsked()
    }

    private func questionClosed() {
        model.stopAsking()
        if takesAgain {
            takesAgain = false
            showsCamera = true
        }
    }

    private func taken(_ image: UIImage?) async {
        showsCamera = false
        guard let image, let data = await PanelPhotoImage.data(image) else {
            return
        }
        await model.add(data)
        ask()
    }
}
