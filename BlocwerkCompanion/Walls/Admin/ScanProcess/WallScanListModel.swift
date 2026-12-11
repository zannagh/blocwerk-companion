import Foundation
import Observation

/// The "3D scans" page: the wall's scans, Remove for a site admin, and "Process this scan". While a scan is queued,
/// processing or importing, the list is read again every 15 s for as long as the page is open.
@MainActor
@Observable
final class WallScanListModel {
    static let pollInterval = Duration.seconds(15)
    static let queuedMessage = "Processing queued. The wall's 3D runner takes it when it is online."
    static let importingMessage = "Preparing the update from the kept result. This takes some minutes."

    let wallId: UUID
    private(set) var scans: WallScanSettings?
    private(set) var failure: String?
    /// What the last start did.
    private(set) var notice: String?
    private(set) var isBusy = false
    /// The scan whose "Process this scan" panel is open.
    var processing: WallScanSummary?
    /// Waits between two reads while a scan is in progress (tests pass a quicker one).
    @ObservationIgnored var pause: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }

    init(wallId: UUID) {
        self.wallId = wallId
    }

    /// A job or an import works on one of the scans.
    var hasScanInProgress: Bool {
        scans?.scans.contains { $0.status?.isBusy == true } ?? false
    }

    func load(_ service: (any WallAdminService)?) async {
        guard let service else {
            failure = WallAdminError.notAvailable.errorDescription
            return
        }
        do {
            scans = try await service.scanSettings(wallId)
            failure = nil
        } catch {
            failure = Self.text(error)
        }
    }

    func delete(_ service: (any WallAdminService)?, _ scan: WallScanSummary) async {
        guard let service else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            try await service.deleteScan(wallId, scanId: scan.scanId)
            scans?.scans.removeAll { $0.scanId == scan.scanId }
            notice = "Removed the scan and its files."
        } catch {
            failure = Self.text(error)
        }
    }

    /// The panel started the scan: the list is read again and says what happens next, as the web does.
    func started(_ service: (any WallAdminService)?, _ scanId: UUID) async {
        processing = nil
        await load(service)
        let status = scans?.scans.first { $0.scanId == scanId }?.status
        notice = status == .importing ? Self.importingMessage : Self.queuedMessage
    }

    /// Reads the list again every `pollInterval` until no scan is in progress or the page goes away.
    func follow(_ service: (any WallAdminService)?) async {
        while hasScanInProgress && !Task.isCancelled {
            do {
                try await pause(Self.pollInterval)
            } catch {
                return
            }
            await load(service)
        }
    }

    static func text(_ error: any Error) -> String {
        (error as? WallAdminError)?.errorDescription ?? "That did not work. Try again."
    }
}
