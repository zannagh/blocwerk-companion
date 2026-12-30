import Foundation
import Observation

/// The open invitations of a gym, for its admins, and the link of the one made last.
@MainActor
@Observable
final class GymInvitationsModel {
    var role = GymTeamRole.moderator
    private(set) var open: [GymInvitation] = []
    /// Shown this once: the instance does not say it again.
    private(set) var link: GymInvitationLink?
    /// The role that link gives: the picker may say another by now.
    private(set) var linkRole = GymTeamRole.moderator
    /// The instance has no route for invitations.
    private(set) var isUnsupported = false
    private(set) var readError: String?
    private(set) var error: String?
    private(set) var said: String?
    private(set) var isBusy = false
    private var hasRead = false

    private let gymId: UUID
    private let service: any GymService

    init(gymId: UUID, service: any GymService) {
        self.gymId = gymId
        self.service = service
    }

    static let readAgain = "No answer came from the instance. The invitations were read again and show what stands now. "
        + "A link is shown only once: take an invitation back if you don't have its link."

    /// Nothing until the instance answered, nor from one without invitations.
    var isOffered: Bool {
        !isUnsupported && (hasRead || readError != nil)
    }

    @discardableResult
    func load() async -> Bool {
        do {
            let found = try await service.invitations(of: gymId)
            (open, isUnsupported, hasRead, readError) = (found ?? [], found == nil, true, nil)
            return true
        } catch {
            if !Task.isCancelled {
                readError = ActivityError.message(for: error, doing: "load the invitations")
            }
            return false
        }
    }

    func invite() async {
        await run(failed: "The invitation was not made") {
            let asked = role
            do {
                (link, linkRole) = (try await service.invite(as: asked, to: gymId), asked)
            } catch {
                // A lost answer may have made another one: the link from before must not pass for it.
                if !APIError.isRefusal(error) {
                    link = nil
                }
                throw error
            }
        }
    }

    func takeBack(_ invitation: GymInvitation) async {
        await run(failed: "The invitation was not taken back") {
            try await service.takeBack(invitation: invitation.id, of: gymId)
            (link, said) = (nil, "Invitation taken back.")
        }
        // Also after a lost answer: a link that may not work any more is not shown on.
        if !open.contains(where: { $0.id == invitation.id }) {
            link = nil
        }
    }

    private func run(failed: String, _ change: () async throws -> Void) async {
        guard !isBusy else {
            return
        }
        (isBusy, error, said) = (true, nil, nil)
        defer { isBusy = false }
        do {
            try await change()
            await load()
        } catch {
            if APIError.isRefusal(error) {
                self.error = GymSettingsModel.message(for: error, failed: failed)
                await load()
            } else {
                // The instance may have done it all the same: what stands is read, never guessed.
                self.error = await load() ? Self.readAgain : GymSettingsModel.unknown
            }
        }
    }
}
