import Foundation
import Observation
import os

/// "Create Wall", as the web's create page: the wall first (`POST /api/v1/walls`), then its photo. One request id is
/// kept for the whole attempt, so a retry after a lost answer gets the same wall instead of a second one. Once the wall
/// exists the form is gone for good: a photo that fails is said on the next page, never by going back to the form.
/// With a gym it is "Add a wall" there: the same form without the scan, and three points to confirm.
@MainActor
@Observable
final class WallCreateModel {
    static let goneMessage = "The wall from the earlier try is no longer there. Tap Create Wall to make it again."
    static let noAccountMessage = "The app does not know yet which account is signed in. Try again in a moment."
    static let pointsMissing = "Confirm each point above to create the wall."
    private static let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "blocwerk", category: "wall-create")

    /// The gym the wall is made in; nil for a home wall.
    let gymId: UUID?
    var form = WallCreateForm()
    /// What the owner confirms for a wall in a gym.
    var checklist = PublicWallChecklist()
    /// The wall photo as JPEG, at most `WallCreatePhotoPrep.limit`, with its small preview.
    private(set) var photo: WallCreatePhoto?
    /// Detect the holds on the photo, or leave them to be placed by hand.
    var autoDetect = true
    /// "Take a photo" (the default, as before) or "Scan it". The photo stays optional, as it always was.
    var start = WallCreateStart.photo
    /// The wall that was made, once it is.
    private(set) var created: WallCreated?
    /// The instance and signed-in account the page creates for; a scan-first wall is remembered for them only.
    var owner: ScanFirstOwner?
    /// A scan-first wall made earlier still waits for its scan: offered instead of the form.
    private(set) var pendingScan: ScanFirstPending?
    /// The remembered walls are being checked (still there, still the reader's, still without a 3D model).
    private(set) var isCheckingPending = false
    /// The scan-first wall whose scan steps show: just made, or continued.
    private(set) var scanFirst: ScanFirstPending?
    @ObservationIgnored private let memory: ScanFirstMemory
    private(set) var phase = WallCreatePhase.editing
    /// Why the last tap did not make the wall.
    private(set) var failure: String?
    /// The instance answered that it has no create route: the page offers the web's.
    private(set) var isUnavailable = false
    /// A create was sent, so a wall may exist (also when its answer was lost): My Walls is read again on leaving.
    private(set) var mayHaveCreated = false

    private(set) var requestId = UUID()
    private let photoRequestId = UUID()

    init(memory: ScanFirstMemory, gymId: UUID? = nil) {
        self.memory = memory
        self.gymId = gymId
    }
    /// A create with the current `requestId` reached the instance (any answer but "no such route").
    private var sentWithRequestId = false

    var canSubmit: Bool {
        phase == .editing && form.problem == nil && !lacksPoints
    }

    /// A gym's wall is public from the start, so nothing is sent before every point is confirmed.
    var lacksPoints: Bool {
        gymId != nil && !checklist.isComplete
    }

    func setPhoto(_ photo: WallCreatePhoto?) {
        guard let photo else {
            self.photo = nil
            return
        }
        guard photo.jpeg.count <= WallCreatePhotoPrep.limit else {
            failure = "The photo must be under 10 MB."
            return
        }
        failure = nil
        self.photo = photo
    }

    func photoFailed(_ message: String) {
        failure = message
    }

    func submit(_ service: (any WallAdminService)?) async {
        guard canSubmit else {
            failure = form.problem ?? (lacksPoints ? Self.pointsMissing : nil)
            return
        }
        guard let service else {
            failure = WallAdminError.notAvailable.errorDescription
            isUnavailable = true
            return
        }
        let owner = self.owner
        if start == .scan, owner == nil {
            // Remembered for no one, the wall could not be continued after leaving: wait until the account is known.
            Self.log.error("Create Wall and scan without a known account; nothing was created")
            failure = Self.noAccountMessage
            return
        }
        failure = nil
        phase = .creating
        let created: WallCreated
        do {
            created = try await create(service)
        } catch {
            fail(error)
            return
        }
        sentWithRequestId = true
        mayHaveCreated = true
        self.created = created
        if start == .scan, let owner {
            let pending = ScanFirstPending(wallId: created.wallId, wallName: created.name, owner: owner)
            memory.save(pending)
            scanFirst = pending
        }
        await sendPhoto(service, to: created.wallId)
    }

    private func create(_ service: any WallAdminService) async throws -> WallCreated {
        let request = form.request(id: requestId)
        guard let gymId else {
            return try await service.createWall(request)
        }
        return try await service.createGymWall(GymWallCreateRequest(request, confirmed: checklist), in: gymId)
    }

    private func sendPhoto(_ service: any WallAdminService, to wallId: UUID) async {
        // A scan-first wall gets its pictures from the scan flow; a photo picked before switching to Scan it stays here.
        guard start != .scan, let photo else {
            phase = .created(wallId, photoProblem: nil)
            return
        }
        phase = .sendingPhoto(wallId)
        do {
            _ = try await service.uploadPhoto(
                wallId, data: photo.jpeg, contentType: "image/jpeg", autoDetect: autoDetect, requestId: photoRequestId)
            phase = .created(wallId, photoProblem: nil)
        } catch {
            let reason = (error as? WallAdminError)?.errorDescription ?? "It did not arrive."
            phase = .created(wallId, photoProblem: "The photo was not sent: \(reason) Add it in the wall's settings.")
        }
    }

    private func fail(_ error: any Error) {
        phase = .editing
        let known = error as? WallAdminError
        if known == .notAvailable, sentWithRequestId {
            // A replay of an earlier create whose wall was deleted since: start a new attempt instead.
            requestId = UUID()
            sentWithRequestId = false
            failure = Self.goneMessage
        } else if known == .notAvailable {
            isUnavailable = true
            failure = gymId == nil
                ? "This instance cannot create walls from the app yet. Create the wall on the web."
                : "This instance cannot add a wall to a gym from the app yet. Add it on the web."
        } else {
            sentWithRequestId = true
            // A refusal in the instance's words made nothing.
            mayHaveCreated = mayHaveCreated || !Self.isRefusal(known)
            let unclear = gymId == nil ? nil : Self.unclear(error)
            failure = unclear ?? known?.errorDescription ?? "The wall was not created. Try again."
        }
    }

    private static func isRefusal(_ error: WallAdminError?) -> Bool {
        if case .refused = error { true } else { false }
    }

    /// Without an answer nobody knows whether the wall is there. The same request id makes the next tap safe.
    private static func unclear(_ error: any Error) -> String? {
        let reason: String
        switch error as? WallAdminError {
        case .offline, nil: reason = "No answer came."
        case .failed(let words): reason = words
        default: return nil
        }
        return "\(reason) The wall may or may not have been made. Tap Create Wall again to find out: it is never made twice."
    }

    /// The page opened: a scan-first wall still waiting for this account is offered first, once `check` found it still
    /// there, still the reader's and still without a 3D model. The stale ones are forgotten without a word.
    func lookForPendingScan(_ check: ScanFirstCheck) async {
        guard gymId == nil, phase == .editing, scanFirst == nil, pendingScan == nil, !isCheckingPending, let owner else {
            return
        }
        let entries = memory.load(for: owner)
        guard !entries.isEmpty else {
            return
        }
        isCheckingPending = true
        defer { isCheckingPending = false }
        let waiting = await check.firstWaiting(entries, in: memory)
        // An account switched meanwhile: the answer is for the owner before, so it is not shown to the one now.
        if !Task.isCancelled, self.owner == owner, phase == .editing, scanFirst == nil {
            pendingScan = waiting
        }
    }

    func continuePendingScan() {
        scanFirst = pendingScan
        pendingScan = nil
    }

    /// "Make a new wall instead": the waiting wall stays as it is, and no scan is waited for. Another wall still waiting
    /// is offered next; without one the form shows.
    func setPendingScanAside(_ check: ScanFirstCheck) async {
        if let pendingScan {
            memory.clear(pendingScan.wallId)
        }
        pendingScan = nil
        await lookForPendingScan(check)
    }
}
