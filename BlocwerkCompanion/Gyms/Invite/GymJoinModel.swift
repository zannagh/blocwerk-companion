import Foundation
import Observation

/// An invitation to help run a gym, opened by its link. Opening changes nothing; only `accept` does.
@MainActor
@Observable
final class GymJoinModel {
    enum Step: Equatable {
        case loading
        case offered(GymInvitationOffer)
        /// They hold the role already.
        case held(gymId: UUID, gymName: String)
        /// The link does not work, in the instance's words.
        case refused(String)
        /// The instance has no route for invitations.
        case unsupported
        case failed(String)
    }

    private(set) var step = Step.loading
    private(set) var error: String?
    private(set) var isBusy = false
    /// The gym they help run since they accepted.
    private(set) var joined: UUID?

    private let token: String
    private let service: any GymService

    init(token: String, service: any GymService) {
        self.token = token
        self.service = service
    }

    static let alreadyHeld = "You help run this gym already."
    static let notYet = "No answer came from the instance, and the invitation is not accepted yet. Please try again."
    static let unknown = "No answer came, so you may or may not have accepted. Check your connection and try again."

    func load() async {
        guard joined == nil, !isBusy else {
            return
        }
        do {
            let offer = try await service.openInvitation(token)
            step = offer.alreadyHeld ? .held(gymId: offer.gymId, gymName: offer.gymName) : .offered(offer)
            error = nil
        } catch APIError.rejected(let message) {
            step = .refused(message)
        } catch APIError.status(404), APIError.status(405) {
            step = .unsupported
        } catch {
            if !Task.isCancelled {
                notOpened(ActivityError.message(for: error, doing: "open the invitation"))
            }
        }
    }

    /// An offer that was read stays.
    private func notOpened(_ message: String) {
        if case .offered = step {
            error = message
        } else {
            step = .failed(message)
        }
    }

    func accept() async {
        guard case .offered(let offer) = step, !isBusy else {
            return
        }
        (isBusy, error) = (true, nil)
        defer { isBusy = false }
        do {
            joined = try await service.acceptInvitation(token)
        } catch {
            let isHeld = await holdsRole(of: offer)
            if isHeld == true {
                step = .held(gymId: offer.gymId, gymName: offer.gymName)
            } else if APIError.isRefusal(error) {
                self.error = SectionChangeError.message(for: error, failed: "The invitation was not accepted")
            } else {
                self.error = isHeld == nil ? Self.unknown : Self.notYet
            }
        }
    }

    /// The link is used up once it was accepted, so the gym says whether it was, also by a try whose answer was lost.
    /// Nil when the gym can't be read.
    private func holdsRole(of offer: GymInvitationOffer) async -> Bool? {
        do {
            let gym = try await service.details(of: offer.gymId)
            return gym?.isAdmin == true || gym?.myRole == offer.role
        } catch {
            return nil
        }
    }
}
