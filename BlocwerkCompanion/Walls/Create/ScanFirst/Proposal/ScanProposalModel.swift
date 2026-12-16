import Foundation
import Observation

/// The confirmation of a wall's first 3D model, made from its scan. While the scan is processed its state is read with a
/// growing pause before each read (5 s up to 1 min) and the reading stops after `readLimit` reads or `failureLimit` failed ones in a row;
/// then "Check again" starts over. Once a model is proposed, the reader may change only the main surface's angle and
/// whether each unsure piece is part of the wall, then confirm it ("Looks right") or discard it ("Scan again").
@MainActor
@Observable
final class ScanProposalModel {
    static let firstPause = Duration.seconds(5)
    static let longestPause = Duration.seconds(60)
    /// About half an hour of reading at the longest pause.
    static let readLimit = 36
    static let failureLimit = 3
    static let tookLongMessage = "This is taking a while. The wall's 3D runner may be busy or offline. Check again later."

    let wallId: UUID
    let scanId: UUID
    private(set) var stage = ScanProposalStage.waiting
    private(set) var proposal: ScanModelProposal?
    /// The scan's placement report, when the instance has one: its warnings and tips are shown.
    private(set) var placement: ScanPlacementReport?
    /// Why the last Looks right or Scan again did not get through; the proposal stays.
    private(set) var notice: String?
    /// The unsure pieces the reader said are part of the wall.
    private(set) var kept: Set<String> = []
    /// The main surface's angle from vertical, 0 to 90.
    private(set) var angle = 0
    /// Waits between two reads (tests pass a quicker one).
    @ObservationIgnored var pause: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }

    init(wallId: UUID, scanId: UUID) {
        self.wallId = wallId
        self.scanId = scanId
    }

    /// What Looks right sends: the angle and the kept unsure pieces, in the order the proposal lists them.
    var confirmation: ScanModelConfirmation {
        ScanModelConfirmation(angleDeg: angle, keepUnsure: (proposal?.unsure ?? []).map(\.id).filter(kept.contains))
    }

    func setAngle(_ degrees: Int) {
        angle = min(max(degrees, 0), 90)
    }

    func isKept(_ id: String) -> Bool {
        kept.contains(id)
    }

    func setKept(_ id: String, _ keep: Bool) {
        guard proposal?.unsure.contains(where: { $0.id == id }) == true else {
            return
        }
        if keep {
            kept.insert(id)
        } else {
            kept.remove(id)
        }
    }

    /// Reads the scan's state until a model is proposed, processing failed, or reading stops. Leaving the page cancels it.
    func waitForProposal(_ service: (any WallAdminService)?) async {
        guard isWaiting else {
            // Back on the page with a proposal or an answer: nothing is read again, nothing chosen is lost.
            return
        }
        guard let service else {
            stage = .stopped(WallAdminError.notAvailable.errorDescription ?? "Not available.")
            return
        }
        stage = .waiting
        var wait = Self.firstPause
        var failures = 0
        for _ in 0..<Self.readLimit {
            do {
                try await pause(wait)
            } catch {
                return
            }
            wait = min(wait * 2, Self.longestPause)
            do {
                let scans = try await service.scanSettings(wallId)
                failures = 0
                if await settle(scans.scans.first { $0.scanId == scanId }, service) {
                    return
                }
            } catch {
                failures += 1
                if failures >= Self.failureLimit {
                    stage = .stopped(WallScanListModel.text(error))
                    return
                }
            }
        }
        stage = .stopped(Self.tookLongMessage)
    }

    private var isWaiting: Bool {
        if case .stopped = stage {
            return true
        }
        return stage == .waiting
    }

    /// Acts on the scan as listed; true when there is nothing more to wait for.
    private func settle(_ scan: WallScanSummary?, _ service: any WallAdminService) async -> Bool {
        guard let scan else {
            stage = .failed("This scan is no longer on the instance.")
            return true
        }
        placement = scan.placement
        switch scan.status {
        case .modelProposed?:
            await load(service)
            return true
        case .failed?:
            stage = .failed(scan.stage ?? ScanState.failed.label)
            return true
        case .importing?, .imported?:
            // Confirmed meanwhile, on the web or another phone.
            stage = .confirmed
            return true
        default:
            return false
        }
    }

    private func load(_ service: any WallAdminService) async {
        do {
            let proposal = try await service.proposedModel(wallId, scanId: scanId)
            self.proposal = proposal
            setAngle(proposal.angleDeg)
            kept = []
            stage = .proposed
        } catch WallAdminError.conflict(let message) {
            stage = .conflict(message)
        } catch {
            stage = .stopped(WallScanListModel.text(error))
        }
    }

    /// "Looks right": the proposal becomes the wall's model with this angle and these pieces.
    func confirm(_ service: (any WallAdminService)?) async {
        let body = confirmation
        await send(service, done: .confirmed) { try await $0.confirmProposal(self.wallId, scanId: self.scanId, body) }
    }

    /// "Scan again": the proposal is dropped; the wall stays, without a model.
    func discard(_ service: (any WallAdminService)?) async {
        await send(service, done: .discarded) { try await $0.discardProposal(self.wallId, scanId: self.scanId) }
    }

    private func send(
        _ service: (any WallAdminService)?, done: ScanProposalStage, _ call: (any WallAdminService) async throws -> Void
    ) async {
        guard stage == .proposed else {
            return
        }
        guard let service else {
            notice = WallAdminError.notAvailable.errorDescription
            return
        }
        stage = .sending
        notice = nil
        do {
            try await call(service)
            stage = done
        } catch WallAdminError.conflict(let message) {
            stage = .conflict(message)
        } catch {
            stage = .proposed
            notice = WallScanListModel.text(error)
        }
    }
}
