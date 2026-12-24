import Foundation
import Observation

/// Who asked to join a wall, and an admin's decision on each. A request leaves the list only when the instance said so,
/// by its answer or by the next read.
@MainActor
@Observable
final class JoinRequestsModel {
    let wallId: UUID
    /// Nil until read, and where the wall takes no requests.
    private(set) var requests: [JoinRequest]?
    /// Who may not ask again; empty where the server does not say.
    private(set) var blocked: [BlockedRequester] = []
    /// The server lists blocked accounts, so a block can be taken back here.
    private(set) var canUnblock = false
    /// The last read failed; what was read before stays.
    private(set) var readFailed = false
    /// The last unblock, or why a decision was not taken; kept until the next one so it stays when the last row goes.
    private(set) var message: String?
    /// The request being decided.
    private(set) var working: UUID?
    /// What this admin reported: it still waits for the others, so a later read must not bring it back here.
    @ObservationIgnored private var hidden: Set<UUID> = []
    /// Counts reads and decisions: an answer from before either must not bring a decided request back.
    @ObservationIgnored private var generation = 0

    init(wallId: UUID) {
        self.wallId = wallId
    }

    /// Without anybody waiting or blocked there is nothing to show, as on the website.
    var isShown: Bool {
        requests?.isEmpty == false || !blocked.isEmpty || message != nil || readFailed
    }

    func load(from service: (any JoinRequestService)?) async {
        guard let service else {
            return
        }
        generation += 1
        let asked = generation
        do {
            let answer = try await service.pending(wallId: wallId)
            let barred = answer == nil ? (list: [], canUnblock: false) : await readBlocked(service)
            guard asked == generation, !Task.isCancelled else {
                return
            }
            requests = answer?.filter { !hidden.contains($0.id) }
            blocked = barred.list
            canUnblock = barred.canUnblock
            readFailed = false
        } catch {
            guard asked == generation, !Task.isCancelled, !Self.isCancellation(error) else {
                return
            }
            readFailed = true
        }
    }

    /// An older server has no such list. A failed read hides neither who waits nor the list that was read before.
    private func readBlocked(_ service: any JoinRequestService) async -> (list: [BlockedRequester], canUnblock: Bool) {
        do {
            let answer = try await service.blocked(wallId: wallId)
            return (answer ?? [], answer != nil)
        } catch {
            return (blocked, canUnblock)
        }
    }

    func decide(_ request: JoinRequest, _ decision: JoinRequestDecision, with service: (any JoinRequestService)?) async {
        guard let service, working == nil else {
            return
        }
        working = request.id
        message = nil
        defer { working = nil }
        do {
            try await service.decide(wallId: wallId, requestId: request.id, decision)
            generation += 1
            requests?.removeAll { $0.id == request.id }
            if decision == .declineAndBlock {
                await load(from: service)
            }
        } catch {
            message = Self.message(for: error)
            // Decided by another admin, or by this one with the answer lost: the list says which requests still wait.
            await load(from: service)
        }
    }

    /// Takes a request off this admin's list, after they reported it.
    func hide(_ requestId: UUID) {
        hidden.insert(requestId)
        requests?.removeAll { $0.id == requestId }
    }

    func unblock(_ person: BlockedRequester, with service: (any JoinRequestService)?) async {
        guard let service, working == nil else {
            return
        }
        working = person.id
        message = nil
        defer { working = nil }
        do {
            try await service.unblock(wallId: wallId, requestId: person.id)
            generation += 1
            blocked.removeAll { $0.id == person.id }
            message = "Unblocked. This account can ask to join again."
        } catch {
            message = Self.message(for: error)
            await load(from: service)
        }
    }

    private static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.rateLimited, APIError.status(429): "Too many tries. Try again later."
        case APIError.unauthorized: "Sign in again to decide requests."
        case APIError.status(403), APIError.status(404): "You can't decide requests for this wall."
        case APIError.status: "The instance could not save this now. Try again later."
        default: "No answer arrived, so this may or may not be saved. If it is still listed, try again."
        }
    }

    private static func isCancellation(_ error: any Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled
    }
}
