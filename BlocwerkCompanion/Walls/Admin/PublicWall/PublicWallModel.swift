import Foundation
import Observation

/// The owner's "public wall" card. It shows only what the instance said: after a change that was refused or got no
/// answer the setting is read again, and while that fails the card says that it does not know.
@MainActor
@Observable
final class PublicWallModel {
    let wallId: UUID
    /// What holds; nil until read, and where there is nothing to offer.
    private(set) var setting: PublicWallSetting?
    /// A change got no clear answer and the setting could not be read since: whether the wall is public is not known.
    private(set) var isUnclear = false
    private(set) var isBusy = false
    /// The line after a change: that it was saved, or why not.
    private(set) var message: String?
    /// The three points are being confirmed.
    private(set) var isConfirming = false
    var checklist = PublicWallChecklist()

    init(wallId: UUID) {
        self.wallId = wallId
    }

    var isShown: Bool {
        setting?.available == true || isUnclear
    }

    func load(from service: (any PublicWallService)?) async {
        guard let service, !isBusy else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        await read(service)
    }

    func startConfirming() {
        isConfirming = true
        message = nil
    }

    func cancel() {
        isConfirming = false
        checklist = PublicWallChecklist()
    }

    func makePublic(with service: (any PublicWallService)?) async {
        guard checklist.isComplete else {
            return
        }
        let change = PublicWallChange.makePublic(checklist)
        await run(service, done: "The wall is public now.") { try await $0.change(wallId: self.wallId, change) }
    }

    func makePrivate(with service: (any PublicWallService)?) async {
        await run(service, done: "The wall is private again. Visitors can't read it any more.") {
            try await $0.change(wallId: self.wallId, .makePrivate)
        }
    }

    func showLeaderboard(_ shown: Bool, with service: (any PublicWallService)?) async {
        await run(service, done: shown ? "Visitors can see the leaderboard now." : "Only members can see the leaderboard now.") {
            try await $0.showLeaderboard(wallId: self.wallId, shown)
        }
    }

    private func run(
        _ service: (any PublicWallService)?, done: String, _ change: (any PublicWallService) async throws -> PublicWallSetting
    ) async {
        guard let service, !isBusy else {
            return
        }
        isBusy = true
        message = nil
        defer { isBusy = false }
        do {
            setting = try await change(service)
            isUnclear = false
            cancel()
            message = done
        } catch {
            message = Self.message(for: error)
            isUnclear = true
            await read(service)
        }
    }

    /// A failed first read hides the card, the safe way to be wrong; after an unclear change it stays unclear.
    private func read(_ service: any PublicWallService) async {
        do {
            setting = try await service.setting(wallId: wallId)
            isUnclear = false
        } catch {
            return
        }
        if setting?.isPublic != false {
            cancel()
        }
    }

    private static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.rateLimited, APIError.status(429): "Too many tries. Try again later."
        case APIError.unauthorized: "Sign in again to change this."
        case APIError.status(404): "Public walls are switched off on this server."
        case APIError.status: "The instance could not save this now. Try again later."
        default: "No answer arrived, so this may or may not be saved."
        }
    }
}
