import SwiftUI

/// "Create Wall", the web's "+ New Wall" page: name, description, angle and one wall photo. Once the wall is made the
/// Walls tab opens it, as the web does; online only, since each step needs the server's answer.
struct WallCreateView: View {
    @Environment(\.wallAdmin) private var service
    @Environment(\.showWallRoutes) private var showWallRoutes
    @Environment(WallLiveCenter.self) private var live
    @State private var model = WallCreateModel()
    @State private var isPreparing = false

    var body: some View {
        BWPage {
            BWPageTitle("Create Wall")
            if case .created(let wallId, let problem?) = model.phase {
                WallCreatedCard(wallId: wallId, problem: problem)
            } else {
                form
            }
        }
        .bwTopBar()
        .onDisappear {
            // A wall may exist (its photo failed, or the create's answer was lost): My Walls shows it after a swipe back.
            if model.mayHaveCreated {
                live.bumpList()
            }
        }
        .onChange(of: model.phase) { _, phase in
            if case .created(let wallId, nil) = phase {
                showWallRoutes([.wall(wallId)])
            }
        }
    }

    @ViewBuilder
    private var form: some View {
        WallCreateFormCard(form: $model.form)
            .disabled(model.phase.isBusy)
        WallCreatePhotoCard(
            photo: model.photo, autoDetect: $model.autoDetect,
            picked: { data in Task { await prepare { await WallCreatePhotoPrep.photo(from: data) } } },
            taken: { image in Task { await prepare { await WallCreatePhotoPrep.photo(from: image) } } },
            remove: { model.setPhoto(nil) }
        )
        .disabled(model.phase.isBusy || isPreparing)
        if let problem = model.form.problem, !model.form.trimmedName.isEmpty {
            BWNotice(text: problem, kind: .warning)
        }
        if let failure = model.failure {
            BWNotice(text: failure, kind: .danger)
        }
        if model.isUnavailable {
            WebPageCard(path: WallRoute.createWall.webPath, message: "Create the wall on the web for now.")
        }
        Button(model.phase.isBusy ? "Creating..." : "Create Wall") {
            Task { await model.submit(service) }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(!model.canSubmit || isPreparing)
    }

    private func prepare(_ make: () async -> Result<WallCreatePhoto, WallCreatePhotoProblem>) async {
        isPreparing = true
        defer { isPreparing = false }
        switch await make() {
        case .success(let photo): model.setPhoto(photo)
        case .failure(let problem): model.photoFailed(problem.message)
        }
    }
}
