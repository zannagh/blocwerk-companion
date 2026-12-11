import Foundation
import Observation

/// What a wall's admin pages show and change, through the admin service. Each change shows the server's answer;
/// a refusal is shown in `failure` and nothing changes on screen.
@MainActor
@Observable
final class WallAdminModel {
    let wallId: UUID
    private(set) var settings: WallSettings?
    private(set) var scans: WallScanSettings?
    /// The invite link made by the last "New invite link".
    private(set) var newInvite: WallShareLink?
    private(set) var failure: String?
    private(set) var isBusy = false
    /// Set once the wall was deleted or left: the page goes back to My Walls.
    private(set) var isGone = false

    init(wallId: UUID) {
        self.wallId = wallId
    }

    var isAdmin: Bool {
        settings?.myRole == .admin
    }

    func loadSettings(_ service: (any WallAdminService)?) async {
        await run(service) { settings = try await $0.settings(wallId) }
    }

    func loadScans(_ service: (any WallAdminService)?) async {
        await run(service) { scans = try await $0.scanSettings(wallId) }
    }

    func change(_ service: (any WallAdminService)?, _ change: WallSettingsChange) async {
        await run(service) { settings = try await $0.change(wallId, change) }
    }

    /// Sends the wall's first photo; `autoDetect` false leaves the holds to be placed by hand.
    func uploadPhoto(_ service: (any WallAdminService)?, data: Data, contentType: String, autoDetect: Bool = true) async {
        guard data.count <= WallSettings.photoLimit else {
            failure = "The photo is larger than 20 MB. Choose a smaller one."
            return
        }
        let requestId = UUID()
        await run(service) { service in
            let sha = try await service.uploadPhoto(
                wallId, data: data, contentType: contentType, autoDetect: autoDetect, requestId: requestId)
            settings?.photoSha = sha
        }
    }

    /// Changes a member's role; true when the instance did.
    func setRole(_ service: (any WallAdminService)?, of userId: UUID, to role: WallRole) async -> Bool {
        await run(service) { try await $0.setRole(wallId, userId: userId, role: role) }
    }

    /// Removes a member; true when the instance did.
    func remove(_ service: (any WallAdminService)?, _ userId: UUID) async -> Bool {
        await run(service) { try await $0.removeMember(wallId, userId: userId) }
    }

    func rotateInvite(_ service: (any WallAdminService)?) async {
        await run(service) { newInvite = try await $0.rotateInvite(wallId) }
    }

    func setScanMode(_ service: (any WallAdminService)?, on: Bool) async {
        await run(service) { scans = try await $0.setScanMode(wallId, on ? .scan : .panels) }
    }

    func deleteScan(_ service: (any WallAdminService)?, _ scan: WallScanSummary) async {
        await run(service) { service in
            try await service.deleteScan(wallId, scanId: scan.scanId)
            scans?.scans.removeAll { $0.scanId == scan.scanId }
        }
    }

    func deleteWall(_ service: (any WallAdminService)?, confirmingName name: String) async {
        await run(service) { service in
            try await service.deleteWall(wallId, confirmingName: name)
            isGone = true
        }
    }

    func leave(_ service: (any WallAdminService)?, keepBetaVideos: Bool) async {
        await run(service) { service in
            try await service.leaveWall(wallId, keepBetaVideos: keepBetaVideos)
            isGone = true
        }
    }

    @discardableResult
    private func run(_ service: (any WallAdminService)?, _ work: (any WallAdminService) async throws -> Void) async -> Bool {
        guard let service else {
            failure = WallAdminError.notAvailable.errorDescription
            return false
        }
        isBusy = true
        failure = nil
        defer { isBusy = false }
        do {
            try await work(service)
            return true
        } catch {
            failure = (error as? WallAdminError)?.errorDescription ?? "That did not work. Try again."
            return false
        }
    }
}
