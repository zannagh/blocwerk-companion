import Foundation
import Observation

/// The steps after "Create Wall and scan": the scan recorded for the new wall, its upload (the existing upload, fixed to
/// this wall, which asks for the panel photos), then one question to the instance whether it can process the scan. A
/// refusal (an instance that does not create walls from scans yet) is shown as the instance words it and leads to the
/// photo path; nothing is retried by itself. Until the upload starts the wall is kept in `ScanFirstMemory`, so leaving
/// and coming back picks up the same wall and the scan recorded for it.
@MainActor
@Observable
final class WallScanFirstModel {
    static let noScanMessage = "No finished scan was saved. Start scanning again."

    let wallId: UUID
    let wallName: String
    /// The scan recorded for this wall.
    private(set) var package: CapturePackage?
    /// Set once the scan arrived: the instance's answer, or the question on its way.
    private(set) var outcome: ScanFirstStep?
    /// The scan whose proposed 3D model is waited for, once processing started (also after coming back to the wall).
    private(set) var proposalScanId: UUID?
    private(set) var notice: String?
    /// The instance's word on whether a scan computer can take the arrived scan, to tell before processing starts.
    private(set) var runnerNotice: ScanRunnerNotice?
    /// When the recorder was opened: only a scan started since then is this wall's.
    private var recordingSince: Date?
    /// What is kept on the device while the upload has not started.
    @ObservationIgnored private var pending: ScanFirstPending
    @ObservationIgnored private let memory: ScanFirstMemory

    init(pending: ScanFirstPending, memory: ScanFirstMemory) {
        wallId = pending.wallId
        wallName = pending.wallName
        self.pending = pending
        self.memory = memory
        if let scanId = pending.proposalScanId {
            proposalScanId = scanId
            outcome = .started
        }
    }

    func step(record: ScanUploadRecord?) -> ScanFirstStep {
        if proposalScanId != nil, outcome == .started {
            return .started
        }
        guard let package else {
            return .scan
        }
        guard let record, record.wallId == wallId else {
            return .upload(package)
        }
        guard record.status.isReceived else {
            return .uploading(package)
        }
        return outcome ?? .checking
    }

    /// Coming back to a wall left after its recording: the newest finished scan started since the recorder last opened
    /// is picked again, without a notice when there is none.
    func resume(_ packages: [CapturePackage]) {
        guard package == nil, let since = pending.recordingSince else {
            return
        }
        package = Self.newest(in: packages, since: since)
    }

    func recordingOpened(at date: Date = .now) {
        recordingSince = date
        notice = nil
        if package == nil {
            pending.recordingSince = date
            memory.save(pending)
        }
    }

    /// The recorder closed: the newest finished scan started since it opened becomes this wall's. Closing without one
    /// keeps the scan chosen before, if any.
    func recordingClosed(_ packages: [CapturePackage]) {
        guard let since = recordingSince else {
            return
        }
        recordingSince = nil
        guard let recorded = Self.newest(in: packages, since: since) else {
            notice = package == nil ? Self.noScanMessage : nil
            return
        }
        if package != nil {
            // A second recording replaces the first: on return the newer one is found.
            pending.recordingSince = since
            memory.save(pending)
        }
        package = recorded
        outcome = nil
    }

    /// The step on screen: once the upload has started (or the scan arrived) the wall no longer waits on this device.
    func stepShown(_ step: ScanFirstStep) {
        switch step {
        case .scan, .upload, .started:
            // Processing started: the wall stays remembered until the model is checked (`processingStarted`).
            return
        default:
            memory.clear(wallId)
        }
    }

    /// The reader chose the photo instead: the wall stays, and no scan is waited for.
    func abandon() {
        memory.clear(wallId)
    }

    /// Asks the instance once whether it can process the arrived scan. Only a failed question is asked again.
    func checkProcessing(_ service: (any WallAdminService)?) async {
        guard let service else {
            await checkProcessing(asking: nil)
            return
        }
        await checkProcessing { wallId, scanId in try await service.scanProcessInfo(wallId, scanId: scanId) }
    }

    /// As `checkProcessing(_:)`, with the question as a function. A question cancelled (the page was left) is not a
    /// failure: the step goes back to asking, and the page asks once more when it shows again.
    func checkProcessing(asking ask: ((UUID, UUID) async throws -> ScanProcessInfo)?) async {
        guard let scanId = package?.scanId, outcome == nil || isFailed else {
            return
        }
        outcome = .checking
        guard let ask else {
            outcome = .failed(WallAdminError.notAvailable.errorDescription ?? "Not available.")
            return
        }
        do {
            let info = try await ask(wallId, scanId)
            runnerNotice = info.runner
            outcome = info.blocked.map(ScanFirstStep.refused) ?? .ready(scanId)
        } catch WallAdminError.notAvailable {
            // An instance without the panel's route: the process sheet says so and starts with the scan's own photos.
            outcome = .ready(scanId)
        } catch {
            outcome = Task.isCancelled || error is CancellationError ? nil : .failed(WallScanListModel.text(error))
        }
    }

    /// Processing started: the wall is remembered with the scan, so coming back to its page shows the confirmation again.
    func processingStarted() {
        guard let scanId = package?.scanId else {
            return
        }
        outcome = .started
        proposalScanId = scanId
        pending.proposalScanId = scanId
        pending.recordingSince = nil
        memory.save(pending)
    }

    /// "Scan again" on the proposed model (or after processing failed): back to the recorder for the same wall, which
    /// waits on this device again until the next upload starts. The scan sent before is not picked again.
    func scanAgain() {
        package = nil
        outcome = nil
        proposalScanId = nil
        runnerNotice = nil
        notice = nil
        pending.recordingSince = nil
        pending.proposalScanId = nil
        memory.save(pending)
    }

    /// The upload panel deleted the scan or made it a new scan (a new id): read it again from the device, or scan again.
    func packageChanged(_ packages: [CapturePackage]) {
        package = packages.first { $0.url == package?.url && $0.isComplete && $0.scanId != nil }
        outcome = nil
    }

    private var isFailed: Bool {
        if case .failed = outcome {
            return true
        }
        return false
    }

    private static func newest(in packages: [CapturePackage], since: Date) -> CapturePackage? {
        packages
            .filter { $0.isComplete && $0.scanId != nil && ($0.startedAt ?? .distantPast) >= since }
            .max { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
    }
}
