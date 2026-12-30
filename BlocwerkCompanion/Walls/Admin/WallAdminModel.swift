import Foundation
import Observation

/// What a wall's admin pages show and change, through the admin service. Each change shows the server's answer;
/// a refusal is shown in `failure` and nothing changes on screen.
@MainActor
@Observable
final class WallAdminModel {
    let wallId: UUID
    private(set) var settings: WallSettings?
    /// The invite link made by the last "New invite link".
    private(set) var newInvite: WallShareLink?
    private(set) var failure: String?
    private(set) var isBusy = false
    /// Set once the wall was deleted or left: the page goes back to My Walls.
    private(set) var isGone = false
    /// A deleted or left wall no longer waits for a scan on this device.
    @ObservationIgnored private let scanFirstMemory: ScanFirstMemory

    init(wallId: UUID, scanFirstMemory: ScanFirstMemory = .app) {
        self.wallId = wallId
        self.scanFirstMemory = scanFirstMemory
    }

    var isAdmin: Bool {
        settings?.myRole == .admin
    }

    /// Admins and moderators, as on the web.
    var mayChangeGrades: Bool {
        isAdmin || settings?.myRole == .moderator
    }

    func loadSettings(_ service: (any WallAdminService)?) async {
        await run(service) { settings = try await $0.settings(wallId) }
    }

    /// After something else changed the wall. A failure is about this read only, not about that change.
    func rereadSettings(_ service: (any WallAdminService)?) async {
        if await !run(service, { settings = try await $0.settings(wallId) }) {
            failure = "The wall settings could not be read again. What is shown here may be from before."
        }
    }

    func change(_ service: (any WallAdminService)?, _ change: WallSettingsChange) async {
        await run(service) { settings = try await $0.change(wallId, change) }
    }

    /// What came of it is said at the switch, not at the top of the page.
    func setScanViewOnKiosk(_ service: (any WallAdminService)?, _ shown: Bool) async -> WallScanViewSaid {
        failure = nil
        guard let service else {
            return .notSaved(WallAdminError.notAvailable.errorDescription)
        }
        isBusy = true
        defer { isBusy = false }
        do {
            settings = try await service.change(wallId, WallSettingsChange(showScanViewOnKiosk: shown))
            return .saved(shown)
        } catch WallAdminError.offline {
            return await scanViewStands(service, shown, reason: nil)
        } catch WallAdminError.failed(let reason) {
            return await scanViewStands(service, shown, reason: reason)
        } catch let refusal as WallAdminError {
            return .notSaved(refusal.errorDescription)
        } catch {
            return await scanViewStands(service, shown, reason: "The answer could not be read.")
        }
    }

    /// A change that may have been saved all the same: what stands is read. `reason` is nil when no answer came.
    private func scanViewStands(_ service: any WallAdminService, _ shown: Bool, reason: String?) async -> WallScanViewSaid {
        guard let read = try? await service.settings(wallId) else {
            return .unknown(reason)
        }
        settings = read
        return read.showScanViewOnKiosk == shown ? .saved(shown) : .notSaved(reason)
    }

    /// True when the instance changed it.
    func setInBetweenGrades(_ service: (any WallAdminService)?, allowed: Bool) async -> Bool {
        await run(service) { settings = try await $0.setInBetweenGrades(wallId, allowed: allowed) }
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

    func deleteWall(_ service: (any WallAdminService)?, confirmingName name: String) async {
        await run(service) { service in
            try await service.deleteWall(wallId, confirmingName: name)
            scanFirstMemory.clear(wallId)
            isGone = true
        }
    }

    func leave(_ service: (any WallAdminService)?, keepBetaVideos: Bool) async {
        await run(service) { service in
            try await service.leaveWall(wallId, keepBetaVideos: keepBetaVideos)
            scanFirstMemory.clear(wallId)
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
