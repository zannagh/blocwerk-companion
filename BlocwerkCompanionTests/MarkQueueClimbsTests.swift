import Foundation
import Testing
@testable import Blocwerk

/// The climbs a gym's map and lists show before a read has them.
@MainActor
struct MarkQueueClimbsTests {
    private let boulder = UUID()

    private func queue(_ outcomes: [MarkOutcome]) -> MarkQueue {
        MarkQueue(writer: ScriptedMarkWriter(outcomes), file: nil)
    }

    private func climb(_ type: AscentType, past: UUID? = nil) -> QueuedMark {
        QueuedMark(
            wallId: UUID(), boulderId: boulder,
            action: .logAttempt(type: type, requestId: UUID(), at: .now, laps: nil, pastSessionId: past))
    }

    private func section(best: AscentType?) -> SectionBoulders {
        let hung = SectionBoulder(
            id: boulder, name: "Green", grade: "7A", holdColor: "green", setOn: nil, rule: nil, isTakenDown: false, myBest: best)
        return SectionBoulders(id: UUID(), name: "Mushroom", isClosed: false, hasArchive: false, boulders: [hung])
    }

    /// What the row of the section's list says.
    private func row(_ queue: MarkQueue, best: AscentType? = nil, readAt: Date = .distantPast) -> AscentType? {
        section(best: best).boulders(with: queue.climbs(since: readAt)).first?.myBest
    }

    @Test func aClimbThatWaitsShowsInTheRowAndTheBestOneStays() async {
        // Parked climbs stand for any that could not be sent yet.
        let queue = queue([.needsTerms, .needsTerms])
        queue.add(climb(.send))
        await queue.settle()
        queue.add(climb(.attempt))
        await queue.settle()
        #expect(queue.entries.count == 2)
        #expect(row(queue) == .send)
        #expect(row(queue, best: .flash) == .flash, "the instance knows a better one")
    }

    @Test func aClimbTakenBackLeavesNothingInTheRow() async {
        let queue = queue([.needsTerms])
        let sent = climb(.send)
        queue.add(sent)
        await queue.settle()
        #expect(row(queue) == .send)
        #expect(queue.cancel(sent.id))
        #expect(row(queue) == nil)
        #expect(row(queue, best: .attempt) == .attempt)
    }

    @Test func aRefusedClimbLeavesNothingInTheRow() async {
        let queue = queue([.permanent("The boulder is gone.")])
        queue.add(climb(.send))
        #expect(row(queue) == .send, "on its way")
        await queue.settle()
        #expect(queue.refusals.count == 1)
        #expect(row(queue) == nil)
    }

    @Test func anAppliedClimbStaysUntilAReadThatHasIt() async {
        let queue = queue([.applied])
        let before = Date.now
        queue.add(climb(.send))
        await queue.settle()
        #expect(queue.entries.isEmpty)
        #expect(row(queue, readAt: before) == .send, "the list was read before it")
        #expect(row(queue, readAt: .now.addingTimeInterval(1)) == nil, "a later read is the instance's word")
    }

    @Test func aPastDayShowsOnlyClimbsOfThePastSession() async {
        let queue = queue([.needsTerms, .needsTerms])
        queue.add(climb(.flash))
        await queue.settle()
        #expect(queue.climbs(since: .distantPast, onPastDay: true).isEmpty)
        queue.add(climb(.send, past: UUID()))
        await queue.settle()
        #expect(queue.climbs(since: .distantPast, onPastDay: true) == [boulder: .send])
    }
}
