import Foundation
import Observation

/// The steps after "Create Wall and scan": the scan recorded for the new wall, its upload (the existing upload, fixed to
/// this wall, which asks for the panel photos), then one question to the instance whether it can process the scan. A
/// refusal (an instance that does not create walls from scans yet) is shown as the instance words it and leads to the
/// photo path; nothing is retried by itself.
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
    private(set) var notice: String?
    /// When the recorder was opened: only a scan started since then is this wall's.
    private var recordingSince: Date?

    init(wallId: UUID, wallName: String) {
        self.wallId = wallId
        self.wallName = wallName
    }

    func step(record: ScanUploadRecord?) -> ScanFirstStep {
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

    func recordingOpened(at date: Date = .now) {
        recordingSince = date
        notice = nil
    }

    /// The recorder closed: the newest finished scan started since it opened becomes this wall's. Closing without one
    /// keeps the scan chosen before, if any.
    func recordingClosed(_ packages: [CapturePackage]) {
        guard let since = recordingSince else {
            return
        }
        recordingSince = nil
        let recorded = packages
            .filter { $0.isComplete && $0.scanId != nil && ($0.startedAt ?? .distantPast) >= since }
            .max { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
        guard let recorded else {
            notice = package == nil ? Self.noScanMessage : nil
            return
        }
        package = recorded
        outcome = nil
    }

    /// Asks the instance once whether it can process the arrived scan. Only a failed question is asked again.
    func checkProcessing(_ service: (any WallAdminService)?) async {
        guard let scanId = package?.scanId, outcome == nil || isFailed else {
            return
        }
        outcome = .checking
        guard let service else {
            outcome = .failed(WallAdminError.notAvailable.errorDescription ?? "Not available.")
            return
        }
        do {
            let info = try await service.scanProcessInfo(wallId, scanId: scanId)
            outcome = info.blocked.map(ScanFirstStep.refused) ?? .ready(scanId)
        } catch WallAdminError.notAvailable {
            // An instance without the panel's route: the process sheet says so and starts with the scan's own photos.
            outcome = .ready(scanId)
        } catch {
            outcome = .failed(WallScanListModel.text(error))
        }
    }

    func processingStarted() {
        outcome = .started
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
}
