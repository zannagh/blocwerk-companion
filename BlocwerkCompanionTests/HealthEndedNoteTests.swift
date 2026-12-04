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

    private func finish(_ session: ClimbingSession, activity: UUID) -> SessionFinish {
        SessionFinish(session: session, activity: ActivityDetail(
            id: activity, startedAt: start, durationMinutes: 40, durationIsManual: false, boulders: [], hangboard: [],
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
        #expect(ended.became(HealthSaveWorld.session(from: 100.9)))
        #expect(!ended.became(HealthSaveWorld.session(from: 101.1)))
        #expect(ended.became(HealthSaveWorld.session(from: 40, to: 20)))
        #expect(!ended.became(HealthSaveWorld.session(from: 39.9, to: 20)))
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
