import SwiftUI

/// "Create Wall", the web's "+ New Wall" page: name, description, angle and one wall photo, as before, with "Scan it
/// instead" one tap away. Once a photo-first wall is made the Walls tab opens it, as the web does; a scan-first wall goes
/// on to its scan here. A scan-first wall left before its upload started is offered first, so it is not made twice.
/// Online only, since each step needs the server's answer. With a gym it is "Add a wall" there, as on the web: a photo, no
/// scan, and the points of a public wall.
struct WallCreateView: View {
    private let gymName: String?
    @Environment(\.wallAdmin) private var service
    @Environment(\.showWallRoutes) private var showWallRoutes
    @Environment(WallLiveCenter.self) private var live
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.wallDataSource) private var dataSource
    @State private var model: WallCreateModel
    @State private var limit = WallLimitModel()
    @State private var isPreparing = false
    @AppStorage(MockScanAvailability.settingKey) private var mockSetting = false

    init(gymId: UUID? = nil, gymName: String? = nil) {
        self.gymName = gymName
        _model = State(initialValue: WallCreateModel(memory: .app, gymId: gymId))
    }

    /// Nil until the instance said who is signed in: a scan-first wall is then not made (see `WallCreateModel.submit`).
    private var owner: ScanFirstOwner? {
        ScanFirstOwner(instance: instances.active, account: auth.readerId)
    }

    private var canScan: Bool {
        model.gymId == nil && (DeviceSupport.isSupported || MockScanAvailability.isEnabled(setting: mockSetting))
    }

    /// The gym stands behind its new wall, so that back leads there.
    private var gymRoute: [WallRoute] { model.gymId.map { [.gym($0)] } ?? [] }

    private var webPath: String {
        guard let gymId = model.gymId else {
            return WallRoute.createWall.webPath
        }
        return WallRoute.createGymWall(gymId: gymId, gymName: "").webPath
    }

    var body: some View {
        BWPage {
            BWPageTitle(gymName.map { "Add a wall to \($0)" } ?? "Create Wall")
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
            } else if let allowance = limit.allowance, !allowance.mayAdd, !model.mayHaveCreated {
                WallLimitCard(model: limit, allowance: allowance, service: service)
            } else {
                if let standing = limit.allowance?.standing {
                    Text(standing).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
                }
                form
            }
        }
        .bwTopBar()
        .task(id: owner) {
            model.owner = owner
            await model.lookForPendingScan(.live(dataSource))
        }
        .task(id: owner) { await readLimit() }
        // Refused, perhaps by the limit, reached elsewhere meanwhile.
        .onChange(of: model.failure) { _, failure in
            if failure != nil {
                Task { await readLimit() }
            }
        }
        .onDisappear {
            // A wall may exist (its photo failed, or the create's answer was lost): My Walls shows it after a swipe back.
            if model.mayHaveCreated {
                live.bumpList()
            }
        }
        .onChange(of: model.phase) { _, phase in
            if case .created(let wallId, nil) = phase, model.start != .scan {
                showWallRoutes(gymRoute + [.wall(wallId)])
            }
        }
    }

    /// A gym's wall does not count against the limit.
    private func readLimit() async {
        if model.gymId == nil {
            await limit.load(service)
        }
    }

    @ViewBuilder
    private var form: some View {
        WallCreateFormCard(form: $model.form)
            .disabled(model.phase.isBusy)
        start
            .disabled(model.phase.isBusy || isPreparing)
        if model.gymId != nil {
            WallCreateGymPoints(checklist: $model.checklist)
                .disabled(model.phase.isBusy)
        }
        if let problem = model.form.problem, !model.form.trimmedName.isEmpty {
            BWNotice(text: problem, kind: .warning)
        } else if model.form.problem == nil, model.lacksPoints {
            Text(WallCreateModel.pointsMissing).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
        if let failure = model.failure {
            BWNotice(text: failure, kind: .danger)
        }
        if model.isUnavailable {
            WebPageCard(path: webPath, message: "Create the wall on the web for now.")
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
