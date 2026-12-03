import SwiftUI

/// "Panel photos" for a wall admin: new photos of the wall's panels for an update. After each photo the app asks which
/// panel it is, next to the panels' old photos. `-bwPanelSample question|list` starts with sample photos.
struct PanelPhotosPage: View {
    let wallId: UUID

    @Environment(\.wallDataSource) private var source
    @Environment(AuthStore.self) private var auth
    @State private var model: PanelPhotosModel
    @State private var showsCamera = false
    @State private var showsQuestion = false
    @State private var takesAgain = false

    init(wallId: UUID) {
        self.wallId = wallId
        _model = State(initialValue: PanelPhotosModel(wallId: wallId))
    }

    var body: some View {
        BWPage {
            BWBackTitle(title: "Panel photos")
            notices
            if model.isSomebodyElses {
                somebodyElses
            } else if let plan = model.plan {
                content(plan).disabled(model.isSending)
            } else if model.isLoading {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .task { await load() }
        .onChange(of: model.asked) { askedAgain() }
        .sheet(isPresented: $showsQuestion, onDismiss: questionClosed) { question }
        .fullScreenCover(isPresented: $showsCamera) {
            PanelCamera { data in Task { await taken(data) } }.ignoresSafeArea()
        }
    }

    @ViewBuilder
    private var notices: some View {
        if let failure = model.failure {
            BWNotice(text: failure, kind: .danger)
        }
        if model.isSent {
            BWNotice(text: "Sent. Check and confirm the update on the website.", kind: .success)
        }
        if let savedAt = model.savedAt {
            OfflineNotice(savedAt: savedAt)
        }
    }

    private var somebodyElses: some View {
        BWCard(title: "Another account's photos") {
            Text("Photos of this wall from another account are waiting on this iPhone. Deleting them cannot be undone.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            Button("Delete them and start") { model.replaceSomebodyElses(reader: auth.readerId) }
                .buttonStyle(BWDangerButtonStyle())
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
        PanelSendCard(model: model, plan: plan) {
            Task { await model.send(source) { source, store, cells in
                PanelUpdateSender(service: PanelUpdateServices.service(for: source, cells: cells), store: store)
            } }
        }
    }

    private var waitingText: String {
        model.draft.waiting.count == 1 ? "Say which panel 1 photo is" : "Say which panel \(model.draft.waiting.count) photos are"
    }

    @ViewBuilder
    private var question: some View {
        if let photo = model.asked {
            PanelQuestionView(model: model, photo: photo, retake: retake)
                .environment(\.wallDataSource, source)
        }
    }

    private func load() async {
        await model.load(source, reader: auth.readerId)
        if await DebugLaunch.addPanelSamples(to: model, source: source) {
            ask()
        }
    }

    private func ask() {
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

    private func taken(_ data: Data?) async {
        showsCamera = false
        guard let data else {
            return
        }
        await model.add(data)
        ask()
    }
}
