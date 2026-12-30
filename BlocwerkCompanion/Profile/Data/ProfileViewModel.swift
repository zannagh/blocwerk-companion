import Foundation
import Observation

/// The Profile's own part: loads the profile, and saves each preference at once. A save shows its value right away
/// and goes back to the stored one, with a sentence, when the instance refuses it.
@MainActor
@Observable
final class ProfileViewModel {
    private(set) var state = ActivityLoadState<MeProfile>.loading
    private(set) var walls: [MeWall] = []
    /// Whether `walls` is what the instance said, or its read failed.
    private(set) var wallsRead = false
    private(set) var wallsFailed = false
    private(set) var isSavingName = false
    private(set) var isSavingAvatar = false
    private(set) var isChangingApple = false
    /// Counts the picture changes, so the avatar reloads although its address stays the same.
    private(set) var avatarRevision = 0
    /// The sentence under the field that failed.
    private(set) var errors: [ProfileField: String] = [:]
    /// The "what others see of you" cards, kept while the Profile lives.
    let publicWalls = ShownAsModel(place: .publicWalls)
    let gyms = ShownAsModel(place: .gyms)

    let service: any ProfileService
    /// The profile as the instance last stored it.
    private var stored: MeProfile?
    private var waiting = 0
    private var lastSave: Task<Void, Never>?

    init(service: any ProfileService) {
        self.service = service
    }

    var profile: MeProfile? {
        if case .loaded(let profile) = state {
            return profile
        }
        return nil
    }

    func load() async {
        if case .failed = state {
            state = .loading
        }
        do {
            let loaded = try await service.profile()
            stored = loaded
            GradeScalePreference.remember(loaded, instance: service.cacheIdentity)
            state = .loaded(loaded)
            await loadWalls()
        } catch is CancellationError {
            return
        } catch {
            state = .failed(Self.message(for: error))
        }
    }

    private func loadWalls() async {
        do {
            walls = try await service.walls()
            wallsRead = true
            wallsFailed = false
        } catch {
            wallsFailed = !Task.isCancelled
        }
    }

    func setHome(_ place: HomePlace?) async {
        await save(.home(place, instead: profile?.homePlace), field: .home, failure: "Couldn't update your home. Please try again.")
    }

    func setGradeScale(preferFont: Bool) async {
        let patch = ProfilePatch(gradeScale: preferFont ? "font" : "v")
        await save(patch, field: .gradeScale, failure: "Couldn't update your preferred grading system. Please try again.")
    }

    func setGymGrades(usual: Bool) async {
        let patch = ProfilePatch(gymGrades: usual ? "usual" : "gym")
        await save(patch, field: .gymGrades, failure: "Couldn't update the grades gyms show you. Please try again.")
    }

    func setNotification(_ option: NotificationOption, enabled: Bool) async {
        let patch = ProfilePatch(notifications: [option.rawValue: enabled])
        await save(patch, field: .notifications, failure: "Couldn't update your notification settings. Please try again.")
    }

    func setSharesInfoOnPublicWalls(_ shares: Bool) async {
        let patch = ProfilePatch(sharesInfoOnPublicWalls: shares)
        await save(patch, field: .publicSharing, failure: "Couldn't update the setting. Please try again.")
    }

    /// Saves what others see. Nothing shows ahead of the instance; nil when it stored the answer.
    func save(_ answer: ShownAs, in place: ShownAsPlace) async -> (any Error)? {
        await enqueue(place.patch(answer), field: place.field, failure: "Couldn't save your answer. Please try again.")
    }

    func clearError(_ field: ProfileField) {
        errors[field] = nil
    }

    /// Link or unlink the Apple ID. Apple's sheet asks first; the profile is read again afterwards, so its flag is the
    /// instance's.
    func linkApple(using authorizer: any AppleAuthorizing) async {
        guard profile != nil, !isChangingApple else {
            return
        }
        isChangingApple = true
        defer { isChangingApple = false }
        do {
            try await AppleLinker.link(service: service, authorizer: authorizer)
            try await reloadProfile()
            errors[.apple] = nil
        } catch let error as AppleSignInError {
            errors[.apple] = error.message
        } catch is CancellationError {
            return
        } catch {
            errors[.apple] = "Could not link your Apple ID. Check your connection and try again."
        }
    }

    func unlinkApple() async {
        guard profile != nil, !isChangingApple else {
            return
        }
        isChangingApple = true
        defer { isChangingApple = false }
        do {
            try await service.unlinkApple()
            try await reloadProfile()
            errors[.apple] = nil
        } catch let error as AppleSignInError {
            errors[.apple] = error.message
        } catch is CancellationError {
            return
        } catch {
            errors[.apple] = "Could not unlink your Apple ID. Check your connection and try again."
        }
    }

    private func reloadProfile() async throws {
        let reloaded = try await service.profile()
        stored = reloaded
        state = .loaded(reloaded)
    }

    /// The new picture, or none: the instance scales it, and the card shows the new one once it is stored.
    func setAvatar(_ image: Data?) async {
        guard profile != nil else {
            return
        }
        isSavingAvatar = true
        defer { isSavingAvatar = false }
        do {
            let updated = if let image {
                try await service.setAvatar(image, contentType: "image/jpeg")
            } else {
                try await service.removeAvatar()
            }
            stored = updated
            state = .loaded(updated)
            avatarRevision += 1
            errors[.avatar] = nil
        } catch is CancellationError {
            return
        } catch {
            errors[.avatar] = Self.refusal(error) ?? "Couldn't update your photo. Please try again."
        }
    }

    func reportAvatarFailure() {
        errors[.avatar] = "That photo could not be read. Pick another one."
    }

    /// Blank or nil goes back to the account name.
    func setDisplayName(_ name: String?) async {
        let trimmed = name?.trimmingCharacters(in: .whitespaces) ?? ""
        isSavingName = true
        defer { isSavingName = false }
        let patch = ProfilePatch(displayName: trimmed.isEmpty ? .clear : .set(trimmed))
        await save(patch, field: .displayName, failure: "Couldn't update your display name. Please try again.")
    }

    /// Shows the patch at once and saves it; when the last save is done, shows what the instance stored, so a refused
    /// one goes back to that.
    private func save(_ patch: ProfilePatch, field: ProfileField, failure: String) async {
        guard let shown = profile else {
            return
        }
        state = .loaded(shown.applying(patch))
        _ = await enqueue(patch, field: field, failure: failure)
    }

    /// Sends the saves one after the other, so an older answer can never overwrite a newer one.
    private func enqueue(_ patch: ProfilePatch, field: ProfileField, failure: String) async -> (any Error)? {
        waiting += 1
        let previous = lastSave
        let work = Task { () -> (any Error)? in
            await previous?.value
            return await send(patch, field: field, failure: failure)
        }
        lastSave = Task { _ = await work.value }
        return await work.value
    }

    private func send(_ patch: ProfilePatch, field: ProfileField, failure: String) async -> (any Error)? {
        defer { waiting -= 1 }
        var refused: (any Error)?
        do {
            let updated = try await service.update(patch)
            stored = updated
            errors[field] = nil
            showAnswers(of: updated)
        } catch let error as CancellationError {
            return error
        } catch {
            refused = error
            errors[field] = Self.refusal(error) ?? failure
        }
        if let stored {
            GradeScalePreference.remember(stored, instance: service.cacheIdentity)
        }
        if waiting == 1, let stored {
            state = .loaded(stored)
        }
        return refused
    }

    /// What others see comes from the instance alone, and shows as soon as it answers, also while other saves wait.
    private func showAnswers(of updated: MeProfile) {
        guard var shown = profile else {
            return
        }
        shown.shownOnPublicWalls = updated.shownOnPublicWalls
        shown.shownInGyms = updated.shownInGyms
        state = .loaded(shown)
    }

    /// The instance's own sentence for a refused change, when it gave one.
    static func refusal(_ error: any Error) -> String? {
        if case APIError.rejected(let message) = error {
            return message
        }
        return nil
    }

    static func message(for error: any Error) -> String {
        if error is DecodingError {
            return "The instance sent a profile this app cannot read. Update the app."
        }
        if case APIError.status(let status) = error, status == 404 {
            return "This instance cannot show your profile in the app yet."
        }
        return "Your profile could not be loaded. Check your connection and try again."
    }
}
