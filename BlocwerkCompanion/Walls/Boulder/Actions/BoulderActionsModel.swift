import Foundation
import Observation

/// The boulder page's actions: the grade proposal and its buttons, publishing and archiving. Each answers at once;
/// a refusal shows in `failure`, and a done publish or archive asks the page to read the wall again.
@MainActor
@Observable
final class BoulderActionsModel {
    let wallId: UUID
    let boulderId: UUID
    private(set) var proposal: GradeProposalState?
    private(set) var failure: String?
    private(set) var isBusy = false

    init(wallId: UUID, boulderId: UUID) {
        self.wallId = wallId
        self.boulderId = boulderId
    }

    func loadProposal(_ service: (any BoulderActionService)?) async {
        guard let service else {
            return
        }
        proposal = try? await service.proposal(wallId, boulderId: boulderId)
    }

    func propose(_ service: (any BoulderActionService)?, grade: String) async -> Bool {
        let requestId = UUID()
        return await run(service) { proposal = try await $0.propose(wallId, boulderId: boulderId, grade: grade, requestId: requestId) }
    }

    func accept(_ service: (any BoulderActionService)?) async {
        guard let open = proposal?.proposal else {
            return
        }
        let done = await run(service) { proposal = try await $0.accept(wallId, boulderId: boulderId, proposal: open) }
        if !done {
            // A proposal changed meanwhile: show the one there is now, with the instance's message.
            let message = failure
            await loadProposal(service)
            failure = message
        }
    }

    func reject(_ service: (any BoulderActionService)?) async {
        guard let open = proposal?.proposal else {
            return
        }
        await run(service) { proposal = try await $0.reject(wallId, boulderId: boulderId, proposalId: open.id) }
    }

    func publish(_ service: (any BoulderActionService)?) async -> Bool {
        await run(service) { try await $0.publish(wallId, boulderId: boulderId) }
    }

    func confirmReview(_ service: (any BoulderActionService)?) async -> Bool {
        await run(service) { try await $0.confirmReview(wallId, boulderId: boulderId) }
    }

    func setArchived(_ service: (any BoulderActionService)?, _ archived: Bool) async -> Bool {
        await run(service) { try await $0.setArchived(wallId, boulderId: boulderId, archived: archived) }
    }

    @discardableResult
    private func run(_ service: (any BoulderActionService)?, _ work: (any BoulderActionService) async throws -> Void) async -> Bool {
        guard let service else {
            failure = BoulderActionError.notAvailable.errorDescription
            return false
        }
        isBusy = true
        failure = nil
        defer { isBusy = false }
        do {
            try await work(service)
            return true
        } catch {
            failure = (error as? LocalizedError)?.errorDescription ?? BoulderActionError.offline.errorDescription
            return false
        }
    }
}
