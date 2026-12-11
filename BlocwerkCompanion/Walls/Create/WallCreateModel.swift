import Foundation
import Observation

/// "Create Wall", as the web's create page: the wall first (`POST /api/v1/walls`), then its photo. One request id is
/// kept for the whole attempt, so a retry after a lost answer gets the same wall instead of a second one. Once the wall
/// exists the form is gone for good: a photo that fails is said on the next page, never by going back to the form.
@MainActor
@Observable
final class WallCreateModel {
    static let photoLimit = 10 * 1024 * 1024

    var form = WallCreateForm()
    /// The wall photo as JPEG, at most `photoLimit`.
    private(set) var photo: Data?
    /// Detect the holds on the photo, or leave them to be placed by hand.
    var autoDetect = true
    private(set) var phase = WallCreatePhase.editing
    /// Why the last tap did not make the wall.
    private(set) var failure: String?
    /// The instance answered that it has no create route: the page offers the web's.
    private(set) var isUnavailable = false

    private(set) var requestId = UUID()
    private let photoRequestId = UUID()

    var canSubmit: Bool {
        phase == .editing && form.problem == nil
    }

    func setPhoto(_ jpeg: Data?) {
        guard let jpeg else {
            photo = nil
            return
        }
        guard jpeg.count <= Self.photoLimit else {
            failure = "The photo must be under 10 MB."
            return
        }
        failure = nil
        photo = jpeg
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
        await sendPhoto(service, to: created.wallId)
    }

    private func sendPhoto(_ service: any WallAdminService, to wallId: UUID) async {
        guard let photo else {
            phase = .created(wallId, photoProblem: nil)
            return
        }
        phase = .sendingPhoto(wallId)
        do {
            _ = try await service.uploadPhoto(
                wallId, data: photo, contentType: "image/jpeg", autoDetect: autoDetect, requestId: photoRequestId)
            phase = .created(wallId, photoProblem: nil)
        } catch {
            let reason = (error as? WallAdminError)?.errorDescription ?? "It did not arrive."
            phase = .created(wallId, photoProblem: "The photo was not sent: \(reason) Add it in the wall's settings.")
        }
    }

    private func fail(_ error: any Error) {
        phase = .editing
        let known = error as? WallAdminError
        if known == .notAvailable {
            isUnavailable = true
            failure = "This instance cannot create walls from the app yet. Create the wall on the web."
        } else {
            failure = known?.errorDescription ?? "The wall was not created. Try again."
        }
    }
}
