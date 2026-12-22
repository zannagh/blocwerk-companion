import SwiftUI

/// After "Create Wall and scan": scan the new wall, upload the scan with its panel photos, then process it. Each step
/// is the existing one (the Wall scan recorder, the upload setup and progress, "Process this scan"). The reader may leave
/// at any point: before the upload starts the wall waits on this device (New Wall and the wall's page offer to continue);
/// after, the upload goes on, and the scan waits in the wall's settings under 3D scans.
struct WallScanFirstView: View {
    @Environment(ScanUploadCenter.self) private var center
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.wallAdmin) private var service
    @Environment(\.showWallRoutes) private var showWallRoutes
    @State private var model: WallScanFirstModel
    @State private var isRecording = false

    init(pending: ScanFirstPending) {
        _model = State(initialValue: WallScanFirstModel(pending: pending, memory: .app))
    }

    private var step: ScanFirstStep {
        model.step(record: model.package?.scanId.flatMap(center.record))
    }

    var body: some View {
        BWCard(title: "Scan \(model.wallName)") {
            if let notice = model.notice {
                BWNotice(text: notice, kind: .warning)
            }
            content
        }
        .task { model.resume(await ownPackages()) }
        .onChange(of: step, initial: true) { _, step in model.stepShown(step) }
        .task(id: step == .checking) {
            if step == .checking {
                await model.checkProcessing(service)
            }
        }
        .fullScreenCover(isPresented: $isRecording, onDismiss: recordingClosed) {
            if DeviceSupport.isSupported {
                WallScanRecorder { isRecording = false }
            } else {
                MockScanScreen { isRecording = false }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case .scan:
            Text("The wall is created. Scan it with the LiDAR scanner: the How to scan page shows how to move.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            Button("Start scanning", systemImage: "camera.viewfinder") {
                model.recordingOpened()
                isRecording = true
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            photoInstead
        case .upload(let package):
            upload(package)
        case .uploading(let package):
            if let scanId = package.scanId, let record = center.record(scanId) {
                ScanUploadProgressPanel(package: package, record: record) { reloadPackage() }
            }
            leaveNote
        case .checking:
            BWLoadingText()
        default:
            WallScanFirstOutcome(model: model)
        }
    }

    @ViewBuilder
    private func upload(_ package: CapturePackage) -> some View {
        if let client = instances.client, let scanId = package.scanId {
            ScanUploadSetup(
                package: package, scanId: scanId, client: client,
                fixedWall: WallSummary(id: model.wallId, name: model.wallName, photoSha: nil, boulderCount: nil),
                isNewWall: true)
        } else {
            BWNotice(text: "Sign in to an instance to upload this scan.", kind: .info)
        }
    }

    private var photoInstead: some View {
        Button("Take a photo instead", systemImage: "camera") {
            model.abandon()
            showWallRoutes([.wall(model.wallId), .wallSettings(model.wallId)])
        }
        .buttonStyle(BWSecondaryButtonStyle(compact: true))
    }

    private var leaveNote: some View {
        Text("You can leave this page: the upload goes on, and the scan waits in the wall's settings under 3D scans.")
            .bwFont(.small)
            .foregroundStyle(.bwTextSecondary)
    }

    /// The saved scans that may be this wall's: never another account's.
    private func ownPackages() async -> [CapturePackage] {
        let packages = (try? await PackageStore().load()) ?? []
        return packages.filter {
            ScanAccess.of(
                $0, record: $0.scanId.flatMap(center.record), reader: auth.markReader,
                instance: auth.instance.map(WallCaches.partition(for:))).isUsable
        }
    }

    private func recordingClosed() {
        Task { model.recordingClosed(await ownPackages()) }
    }

    private func reloadPackage() {
        Task { model.packageChanged(await ownPackages()) }
    }
}
