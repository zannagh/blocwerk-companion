import SwiftUI

/// "Create Wall", the web's "+ New Wall" page: name, description, angle and one wall photo. Once the wall is made the
/// Walls tab opens it, as the web does; online only, since each step needs the server's answer.
struct WallCreateView: View {
    @Environment(\.wallAdmin) private var service
    @Environment(\.showWallRoutes) private var showWallRoutes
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
            picked: { data in Task { await prepare(data) } },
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

    private func prepare(_ data: Data) async {
        isPreparing = true
        defer { isPreparing = false }
        switch await WallCreatePhotoPrep.jpeg(from: data) {
        case .success(let jpeg): model.setPhoto(jpeg)
        case .failure(let problem): model.photoFailed(problem.message)
        }
    }
}
