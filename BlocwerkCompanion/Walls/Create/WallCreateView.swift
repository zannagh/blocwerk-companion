import SwiftUI

/// "Create Wall", the web's "+ New Wall" page: name, description, angle and one wall photo, as before, with "Scan it
/// instead" one tap away. Once a photo-first wall is made the Walls tab opens it, as the web does; a scan-first wall goes
/// on to its scan here. A scan-first wall left before its upload started is offered first, so it is not made twice.
/// Online only, since each step needs the server's answer.
struct WallCreateView: View {
    @Environment(\.wallAdmin) private var service
    @Environment(\.showWallRoutes) private var showWallRoutes
    @Environment(WallLiveCenter.self) private var live
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.wallDataSource) private var dataSource
    @State private var model = WallCreateModel(memory: .app)
    @State private var isPreparing = false
    @AppStorage(MockScanAvailability.settingKey) private var mockSetting = false

    /// Nil until the instance said who is signed in: a scan-first wall is then not made (see `WallCreateModel.submit`).
    private var owner: ScanFirstOwner? {
        ScanFirstOwner(instance: instances.active, account: auth.readerId)
    }

    private var canScan: Bool { DeviceSupport.isSupported || MockScanAvailability.isEnabled(setting: mockSetting) }

    var body: some View {
        BWPage {
            BWPageTitle("Create Wall")
            if case .created(let wallId, let problem?) = model.phase {
                WallCreatedCard(wallId: wallId, problem: problem)
            } else if let scanFirst = model.scanFirst {
                WallScanFirstView(pending: scanFirst)
            } else if model.isCheckingPending {
                ProgressView().frame(maxWidth: .infinity)
            } else if let pending = model.pendingScan {
                ScanFirstResumeCard(
                    pending: pending, setAsideTitle: "Make a new wall instead",
                    onContinue: model.continuePendingScan,
                    onSetAside: { Task { await model.setPendingScanAside(.live(dataSource)) } })
            } else {
                form
            }
        }
        .bwTopBar()
        .task(id: owner) {
            model.owner = owner
            await model.lookForPendingScan(.live(dataSource))
        }
        .onDisappear {
            // A wall may exist (its photo failed, or the create's answer was lost): My Walls shows it after a swipe back.
            if model.mayHaveCreated {
                live.bumpList()
            }
        }
        .onChange(of: model.phase) { _, phase in
            if case .created(let wallId, nil) = phase, model.start != .scan {
                showWallRoutes([.wall(wallId)])
            }
        }
    }

    @ViewBuilder
    private var form: some View {
        WallCreateFormCard(form: $model.form)
            .disabled(model.phase.isBusy)
        start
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
        Button(model.phase.isBusy ? "Creating..." : model.start == .scan ? "Create Wall and scan" : "Create Wall") {
            Task { await model.submit(service) }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(!model.canSubmit || isPreparing)
    }

    @ViewBuilder
    private var start: some View {
        switch model.start {
        case .photo:
            WallCreatePhotoCard(
                photo: model.photo, autoDetect: $model.autoDetect,
                picked: { data in Task { await prepare { await WallCreatePhotoPrep.photo(from: data) } } },
                taken: { image in Task { await prepare { await WallCreatePhotoPrep.photo(from: image) } } },
                remove: { model.setPhoto(nil) }
            )
            if canScan {
                Button("Scan it instead", systemImage: "camera.viewfinder") { model.start = .scan }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        case .scan:
            WallCreateScanCard { model.start = .photo }
        }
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
