import Foundation
import Observation

/// "Create Wall", as the web's create page: the wall first (`POST /api/v1/walls`), then its photo. One request id is
/// kept for the whole attempt, so a retry after a lost answer gets the same wall instead of a second one. Once the wall
/// exists the form is gone for good: a photo that fails is said on the next page, never by going back to the form.
@MainActor
@Observable
final class WallCreateModel {
    static let goneMessage = "The wall from the earlier try is no longer there. Tap Create Wall to make it again."

    var form = WallCreateForm()
    /// The wall photo as JPEG, at most `WallCreatePhotoPrep.limit`, with its small preview.
    private(set) var photo: WallCreatePhoto?
    /// Detect the holds on the photo, or leave them to be placed by hand.
    var autoDetect = true
    /// "Take a photo" (the default, as before) or "Scan it". The photo stays optional, as it always was.
    var start = WallCreateStart.photo
    /// The wall that was made, once it is.
    private(set) var created: WallCreated?
    /// The instance the page creates on; a scan-first wall is remembered for it.
    var instance: URL?
    /// A scan-first wall made earlier still waits for its scan: offered instead of the form.
    private(set) var pendingScan: ScanFirstPending?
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

    init(memory: ScanFirstMemory = ScanFirstMemory()) {
        self.memory = memory
    }
    /// A create with the current `requestId` reached the instance (any answer but "no such route").
    private var sentWithRequestId = false

    var canSubmit: Bool {
        phase == .editing && form.problem == nil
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
            failure = form.problem
            return
        }
        guard let service else {
            failure = WallAdminError.notAvailable.errorDescription
            isUnavailable = true
            return
        }
        failure = nil
        phase = .creating
        let created: WallCreated
        do {
            created = try await service.createWall(form.request(id: requestId))
        } catch {
            fail(error)
            return
        }
        sentWithRequestId = true
        mayHaveCreated = true
        self.created = created
        if start == .scan {
            let pending = ScanFirstPending(wallId: created.wallId, wallName: created.name, instance: instance)
            memory.save(pending)
            scanFirst = pending
        }
        await sendPhoto(service, to: created.wallId)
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
            failure = "This instance cannot create walls from the app yet. Create the wall on the web."
        } else {
            sentWithRequestId = true
            mayHaveCreated = true
            failure = known?.errorDescription ?? "The wall was not created. Try again."
        }
    }

    /// The page opened: a scan-first wall still waiting on this instance is offered first.
    func lookForPendingScan() {
        guard phase == .editing, scanFirst == nil else {
            return
        }
        pendingScan = memory.load(for: instance)
    }

    func continuePendingScan() {
        scanFirst = pendingScan
        pendingScan = nil
    }

    /// "Make a new wall instead": the waiting wall stays as it is, and no scan is waited for.
    func setPendingScanAside() {
        if let pendingScan {
            memory.clear(pendingScan.wallId)
        }
        pendingScan = nil
    }
}
