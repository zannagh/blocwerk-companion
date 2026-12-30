import Foundation
import Observation

/// The grade votes of the boulder page. A refused change shows the instance's reason and reads the votes again.
@MainActor
@Observable
final class GradeVotesModel {
    /// The boulder's path on the instance.
    let boulder: String
    private(set) var blocks: [GradeVoteBlock] = []
    /// Who can't vote any more can still take their own vote back: in a gym's section, not on a wall.
    let offersTakeBack: Bool
    /// The instance has no grade votes: the page keeps the grade proposal card.
    private(set) var isMissing = false
    private(set) var refusal: String?
    private(set) var isBusy = false
    /// Counts the saved changes: a read that began before one would bring the old votes back.
    private var changes = 0

    init(boulder: String, offersTakeBack: Bool = false) {
        self.boulder = boulder
        self.offersTakeBack = offersTakeBack
    }

    /// The web card shows only with something to show.
    var isShown: Bool {
        refusal != nil || blocks.contains { $0.canVote || $0.leading != nil || onlyTakesBack($0) }
    }

    /// The vote stands there with nothing but the way to take it back.
    func onlyTakesBack(_ block: GradeVoteBlock) -> Bool {
        offersTakeBack && !block.canVote && block.mine != nil
    }

    /// Reads the votes; a read that fails otherwise keeps the last ones.
    func load(_ service: (any GradeVoteService)?) async {
        guard let service else {
            return
        }
        let before = changes
        do {
            let found = try await service.votes(boulder).laps
            isMissing = false
            if before == changes {
                blocks = found
            }
        } catch APIError.status(404) {
            blocks = []
            isMissing = true
        } catch {}
    }

    /// Sets the reader's vote, or takes it back with nil; true once it is stored.
    @discardableResult
    func vote(_ service: (any GradeVoteService)?, on block: GradeVoteBlock, pick: GradeVotePick?) async -> Bool {
        await save(service) { service in
            guard let pick else {
                return try await service.withdraw(boulder, lap: block.lap)
            }
            return try await service.vote(boulder, GradeVoteRequest(pick: pick, on: block))
        }
    }

    /// The setters' decision; true once it is stored.
    func decide(_ service: (any GradeVoteService)?, on block: GradeVoteBlock, moveTo: String?) async -> Bool {
        await save(service) { try await $0.decide(boulder, GradeDecisionRequest(block: block, moveTo: moveTo)) }
    }

    @discardableResult
    private func save(
        _ service: (any GradeVoteService)?, _ write: (any GradeVoteService) async throws -> GradeVotes
    ) async -> Bool {
        guard let service, !isBusy else {
            return false
        }
        isBusy = true
        refusal = nil
        defer { isBusy = false }
        do {
            blocks = try await write(service).laps
            changes += 1
            return true
        } catch {
            if case APIError.rejected(let message) = error {
                refusal = message
            } else {
                refusal = "That could not be saved. Try again."
            }
            await load(service)
            return false
        }
    }
}
