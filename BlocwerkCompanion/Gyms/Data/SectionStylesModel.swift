import Foundation
import Observation

/// The reader's vote on the boulder's page. A tap shows at once and goes back when it is not saved; it is not queued.
@MainActor
@Observable
final class SectionStylesModel {
    /// The vote as tapped, until the boulder has it.
    private(set) var pending: Set<SectionTag>?
    private(set) var isBusy = false
    private(set) var error: String?

    private let gymId: UUID
    private let boulderId: UUID
    private let service: any GymService

    init(gymId: UUID, boulderId: UUID, service: any GymService) {
        self.gymId = gymId
        self.boulderId = boulderId
        self.service = service
    }

    /// Joins in on a tag, or leaves it. `take` is given the answer in the same step the tap is let go of, so that no
    /// number jumps. True once it is saved.
    @discardableResult
    func toggle(_ tag: SectionTag, on detail: SectionBoulderDetail, take: (SectionStyleAnswer) -> Void) async -> Bool {
        var choice = mine(detail)
        guard !isBusy, choice.contains(tag) || !isFull(detail) else {
            return false
        }
        choice.formSymmetricDifference([tag])
        pending = choice
        return await save(choice, take: take)
    }

    /// Takes back what no chip can: all of the vote, or for somebody who still votes only what the gym has named since.
    @discardableResult
    func takeBack(on detail: SectionBoulderDetail, take: (SectionStyleAnswer) -> Void) async -> Bool {
        guard !isBusy else {
            return false
        }
        return await save(detail.maySayStyles == true ? saved(detail) : [], take: take)
    }

    private func save(_ choice: Set<SectionTag>, take: (SectionStyleAnswer) -> Void) async -> Bool {
        (isBusy, error) = (true, nil)
        defer { isBusy = false }
        do {
            let answer = try await service.say(SectionStyleChoice(choice), about: boulderId, in: gymId)
            take(answer)
            pending = nil
            return true
        } catch {
            pending = nil
            self.error = GradeLogError.mayHaveArrived(error, before: false)
                ? "No answer came, so that may not be saved. Please try again."
                : SectionChangeError.message(for: error, failed: "That was not saved")
            return false
        }
    }
}
