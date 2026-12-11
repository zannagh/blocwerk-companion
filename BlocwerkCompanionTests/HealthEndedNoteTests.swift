import Foundation
import Testing
@testable import Blocwerk

/// Only a session this iPhone's own call closed is noted as ended here, so only one iPhone ever writes it.
@MainActor
struct HealthEndedNoteTests {
    /// A start no other test uses, so notes posted by tests running alongside are told apart.
    private let start = Date.now.addingTimeInterval(-Double.random(in: 3_600...86_400))

    private func session(endedAt: Date? = nil) -> ClimbingSession {
        ClimbingSession(id: UUID(), wallId: UUID(), startedAt: start, endedAt: endedAt)
    }

    private func finish(_ session: ClimbingSession, activity: UUID, boulders: [BoulderAttemptSummary] = []) -> SessionFinish {
        SessionFinish(session: session, activity: ActivityDetail(
            id: activity, startedAt: start, durationMinutes: 40, durationIsManual: false, boulders: boulders, hangboard: [],
            pullups: [], wallName: nil, effort: .unrated))
    }

    private func bar(_ live: ClimbingSession) -> TabBarState {
        let bar = TabBarState()
        bar.session = live
        return bar
    }

    @Test func aFinishThatClosesTheSession_isNoted_withItsActivity() async {
        let live = session()
        let activity = UUID()
        let notes = EndedNotes(start: start)
        await bar(live).finish(with: SessionStubService(finish: finish(session(endedAt: .now), activity: activity)))
        #expect(notes.seen.map(\.activity) == [activity])
    }

    /// What the attempts question starts from.
    @Test func aFinish_notesTheAttemptsLogged() async {
        let boulders = [
            BoulderAttemptSummary(boulderName: "A", grade: nil, bestResult: "Send", attemptCount: 4),
            BoulderAttemptSummary(boulderName: "B", grade: nil, bestResult: "Attempt", attemptCount: 3),
        ]
        let notes = EndedNotes(start: start)
        await bar(session()).finish(with: SessionStubService(
            finish: finish(session(endedAt: .now), activity: UUID(), boulders: boulders)))
        #expect(notes.seen.map(\.logged) == [7])
    }

    @Test func aRepeatedFinish_forASessionEndedElsewhere_isNotNoted() async {
        let live = session()
        let notes = EndedNotes(start: start)
        let endedEarlier = session(endedAt: .now.addingTimeInterval(-600))
        await bar(live).finish(with: SessionStubService(finish: finish(endedEarlier, activity: UUID())))
        #expect(notes.seen.isEmpty)
    }

    @Test func theOldWay_notesOnlyTheSessionItClosed() async {
        let live = session()
        let notes = EndedNotes(start: start)
        await bar(live).finish(with: SessionStubService(active: ClimbingSession(
            id: UUID(), wallId: UUID(), startedAt: start, endedAt: nil)))
        #expect(notes.seen.isEmpty)

        await bar(live).finish(with: SessionStubService(active: live))
        #expect(notes.seen.count == 1 && notes.seen.first?.activity == nil)
    }

    @Test func theActivityPage_withAStaleSession_notesNothing() async {
        let notes = EndedNotes(start: start)
        let service = SessionStubService(active: nil)
        await ActivityViewModel(service: service).endSession()
        #expect(service.calls.prefix(2) == ["active", "end"])
        #expect(notes.seen.isEmpty)
    }

    @Test func theActivityPage_notesTheSessionAFreshReadFoundOpen() async {
        let notes = EndedNotes(start: start)
        await ActivityViewModel(service: SessionStubService(active: session())).endSession()
        #expect(notes.seen.count == 1)
    }

    @Test func aSessionWithItsActivity_matchesOnlyThatActivity() {
        let id = UUID()
        let ended = HealthEndedSession(start: HealthTestData.ago(120), end: HealthTestData.ago(30), activity: id)
        #expect(ended.became(HealthSaveWorld.session(id)))
        #expect(!ended.became(HealthSaveWorld.session()))
    }

    @Test func withoutItsActivity_theFirstItemMustFallInsideTheSession() {
        let ended = HealthEndedSession(start: HealthTestData.ago(100), end: HealthTestData.ago(40))
        #expect(ended.became(HealthSaveWorld.session(from: 100.9, source: "Events")))
        #expect(!ended.became(HealthSaveWorld.session(from: 101.1, source: "Events")))
        #expect(ended.became(HealthSaveWorld.session(from: 40, to: 20)))
        #expect(!ended.became(HealthSaveWorld.session(from: 39.9, to: 20)))
    }

    /// An item logged before Start makes the activity begin before the session.
    @Test func withoutItsActivity_itsSessionTimesInsideTheSession_match() {
        let ended = HealthEndedSession(start: HealthTestData.ago(100), end: HealthTestData.ago(40))
        #expect(ended.became(HealthSaveWorld.session(from: 101, to: 40, firstItem: 160)))
        #expect(ended.became(HealthSaveWorld.session(from: 100, to: 39, firstItem: 160)))
        #expect(!ended.became(HealthSaveWorld.session(from: 160, to: 40, firstItem: 160)))
        #expect(!ended.became(HealthSaveWorld.session(from: 101.1, to: 40, firstItem: 160)))
        #expect(!ended.became(HealthSaveWorld.session(from: 100, to: 34.9, firstItem: 160)))
        #expect(!ended.became(HealthSaveWorld.session(from: 101, to: 40, firstItem: 160, source: "Events")))
        #expect(!HealthEndedSession(start: ended.start, end: ended.end, activity: UUID())
            .became(HealthSaveWorld.session(from: 101, to: 40, firstItem: 160)))
    }

    /// A morning and an evening session one activity took on: its times lie inside neither, so only the one its first item
    /// falls in matches.
    @Test func twoNotedSessions_withOneActivityInsideNeither_matchOnlyByTheFirstItem() {
        var state = HealthSaveState()
        state.note(HealthEndedSession(start: HealthTestData.ago(300), end: HealthTestData.ago(240)), now: HealthTestData.now)
        state.note(HealthEndedSession(start: HealthTestData.ago(100), end: HealthTestData.ago(40)), now: HealthTestData.now)
        #expect(!state.endedHere(HealthSaveWorld.session(from: 320, to: 40)))
        #expect(state.endedHere(HealthSaveWorld.session(from: 300, to: 40)))

        var evening = HealthSaveState()
        evening.note(HealthEndedSession(start: HealthTestData.ago(100), end: HealthTestData.ago(40)), now: HealthTestData.now)
        #expect(!evening.endedHere(HealthSaveWorld.session(from: 320, to: 40)))
    }

    /// The server's clock may run minutes ahead of the iPhone's: an end 3 minutes after the note's still matches, 6 does not.
    @Test func anActivityEndingAfterTheNote_byClockSkew_matchesWithinFiveMinutes() {
        let ended = HealthEndedSession(start: HealthTestData.ago(100), end: HealthTestData.ago(40))
        #expect(ended.became(HealthSaveWorld.session(from: 100, to: 37, firstItem: 160)))
        #expect(!ended.became(HealthSaveWorld.session(from: 100, to: 34, firstItem: 160)))
    }

    /// One session, one activity with a boulder logged just before Start: the server sets its times to the session's.
    @Test func anActivityTakingOnOneSession_withAnEarlyBoulder_matches() {
        var state = HealthSaveState()
        state.note(HealthEndedSession(start: HealthTestData.ago(100), end: HealthTestData.ago(40)), now: HealthTestData.now)
        #expect(state.endedHere(HealthSaveWorld.session(from: 100, to: 40, firstItem: 160)))
    }

    /// Spanning the morning and the evening session, first item before both, it matches neither note, so no second iPhone writes it too.
    @Test func anActivityTakingOnTwoSessions_matchesNeitherNote() {
        let span = HealthSaveWorld.session(from: 320, to: 40)
        for note in [HealthEndedSession(start: HealthTestData.ago(310), end: HealthTestData.ago(240)),
                     HealthEndedSession(start: HealthTestData.ago(100), end: HealthTestData.ago(40))] {
            var state = HealthSaveState()
            state.note(note, now: HealthTestData.now)
            #expect(!state.endedHere(span))
        }
    }

    /// Each activity is judged by the notes it lies inside: one noted session two activities took on matches both.
    @Test func oneNotedSession_twoActivitiesInsideIt_matchesBoth() {
        var state = HealthSaveState()
        state.note(HealthEndedSession(start: HealthTestData.ago(100), end: HealthTestData.ago(40)), now: HealthTestData.now)
        #expect(state.endedHere(HealthSaveWorld.session(from: 100, to: 70, firstItem: 160)))
        #expect(state.endedHere(HealthSaveWorld.session(from: 60, to: 20)))
        #expect(!state.endedHere(HealthSaveWorld.session(from: 160, to: 100)))
    }

    @Test func aFinishWhoseAnswerWasLost_isAskedAgain_andNoted() async {
        let live = session()
        let activity = UUID()
        let notes = EndedNotes(start: start)
        let service = SessionStubService(finish: finish(session(endedAt: .now), activity: activity), losesFirstFinish: true)
        let bar = bar(live)
        await bar.finish(with: service)
        #expect(service.calls == ["finish", "finish"])
        #expect(notes.seen.map(\.activity) == [activity])
        #expect(bar.endError == nil)
    }

    /// The session page's "End session": an answer without the activity is still noted, and finds the activity whose
    /// first item was logged before Start.
    @Test func theSessionPagesEnd_withoutAnActivityInTheAnswer_findsTheActivityLoggedBeforeStart() async throws {
        let live = session()
        let notes = EndedNotes(start: start)
        await bar(live).finish(with: SessionStubService(finish: SessionFinish(session: session(endedAt: .now), activity: nil)))
        let noted = try #require(notes.seen.first)
        let logged = start.addingTimeInterval(-600)
        let activity = HealthSyncActivity(
            id: UUID(), revision: 1, startedAt: logged, lastEventAt: noted.end, start: noted.start, end: noted.end,
            timeSource: "LiveSession", durationIsManual: false, gymImport: false)
        #expect(noted.activity == nil)
        #expect(noted.became(activity))
    }

    /// The repeat of a finish whose answer was lost goes the old way when the instance has no `finish`.
    @Test func aLostAnswer_thenNoFinishRoute_endsTheOldWay() async {
        let live = session()
        let notes = EndedNotes(start: start)
        let service = SessionStubService(active: live, losesFirstFinish: true)
        await bar(live).finish(with: service)
        #expect(service.calls == ["finish", "finish", "active", "end"])
        #expect(notes.seen.count == 1)
    }

    @Test func aCancelledFinish_isNotAskedAgain() async {
        let live = session()
        let notes = EndedNotes(start: start)
        let service = SessionStubService(
            finish: finish(session(endedAt: .now), activity: UUID()), losesFirstFinish: true, firstFinishError: .cancelled)
        let bar = bar(live)
        await bar.finish(with: service)
        #expect(service.calls == ["finish"])
        #expect(notes.seen.isEmpty)
        #expect(bar.endError != nil)
    }

    @Test func offline_theFinishFails_andNothingIsNoted() async {
        let live = session()
        let notes = EndedNotes(start: start)
        let bar = bar(live)
        await bar.finish(with: SessionStubService(isOffline: true))
        #expect(notes.seen.isEmpty)
        #expect(bar.endError != nil)
    }
}

/// The ended-session notes posted for one start.
private final class EndedNotes: @unchecked Sendable {
    private let lock = NSLock()
    private var notes: [HealthEndedSession] = []
    private var token: (any NSObjectProtocol)?

    init(start: Date) {
        token = NotificationCenter.default.addObserver(forName: .climbingSessionEnded, object: nil, queue: nil) { [weak self] note in
            guard let self, let ended = note.object as? HealthEndedSession, ended.start == start else {
                return
            }
            lock.withLock { notes.append(ended) }
        }
    }

    deinit {
        token.map(NotificationCenter.default.removeObserver)
    }

    var seen: [HealthEndedSession] {
        lock.withLock { notes }
    }
}
