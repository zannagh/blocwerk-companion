import Foundation
import Observation

/// The Profile's own part: loads the profile, and saves each preference at once. A save shows its value right away
/// and goes back to the stored one, with a sentence, when the instance refuses it.
@MainActor
@Observable
final class ProfileViewModel {
    private(set) var state = ActivityLoadState<MeProfile>.loading
    private(set) var walls: [MeWall] = []
    private(set) var isSavingName = false
    /// The sentence under the field that failed.
    private(set) var errors: [ProfileField: String] = [:]

    private let service: any ProfileService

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
            state = .loaded(try await service.profile())
            walls = (try? await service.walls()) ?? []
        } catch is CancellationError {
            return
        } catch {
            state = .failed(Self.message(for: error))
        }
    }

    func setHomeWall(_ id: UUID?) async {
        let patch = ProfilePatch(homeWall: id.map { .set($0) } ?? .clear)
        await save(patch, field: .homeWall, failure: "Couldn't update your main wall. Please try again.")
    }

    func setGradeScale(preferFont: Bool) async {
        let patch = ProfilePatch(gradeScale: preferFont ? "font" : "v")
        await save(patch, field: .gradeScale, failure: "Couldn't update your preferred grading system. Please try again.")
    }

    func setNotification(_ option: NotificationOption, enabled: Bool) async {
        let patch = ProfilePatch(notifications: [option.rawValue: enabled])
        await save(patch, field: .notifications, failure: "Couldn't update your notification settings. Please try again.")
    }

    /// Blank or nil goes back to the account name.
    func setDisplayName(_ name: String?) async {
        let trimmed = name?.trimmingCharacters(in: .whitespaces) ?? ""
        isSavingName = true
        defer { isSavingName = false }
        let patch = ProfilePatch(displayName: trimmed.isEmpty ? .clear : .set(trimmed))
        await save(patch, field: .displayName, failure: "Couldn't update your display name. Please try again.")
    }

    private func save(_ patch: ProfilePatch, field: ProfileField, failure: String) async {
        guard profile != nil else {
            return
        }
        do {
            state = .loaded(try await service.update(patch))
            errors[field] = nil
        } catch is CancellationError {
            return
        } catch {
            errors[field] = failure
        }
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
