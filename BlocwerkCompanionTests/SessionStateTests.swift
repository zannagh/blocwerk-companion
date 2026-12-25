import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct SessionStateTests {
    private func live(_ project: SessionProjectState = .empty) -> ClimbingSession {
        ClimbingSession(id: UUID(), wallId: UUID(), startedAt: .now, endedAt: nil, project: project)
    }

    private func bar(_ session: ClimbingSession) -> TabBarState {
        let bar = TabBarState()
        bar.session = session
        return bar
    }

    private func finish(_ session: ClimbingSession, effort: ActivityEffort) -> SessionFinish {
        SessionFinish(session: session, activity: ActivityDetail(
            id: UUID(), startedAt: .now, durationMinutes: 40, durationIsManual: false, boulders: [], hangboard: [],
            pullups: [], wallName: nil, effort: effort))
    }

    @Test func endingOffersTheRating() async {
        let session = live()
        let bar = bar(session)
        await bar.finish(with: SessionStubService(finish: finish(session, effort: .unrated)))
        #expect(bar.session == nil)
        #expect(bar.finished?.session.id == session.id)
        #expect(bar.items(signedIn: true).first == .tab(.walls))
    }

    @Test func noRatingWithoutTheFieldsOrAHistoryEntry() async {
        let session = live()
        for done in [finish(session, effort: .unsupported), SessionFinish(session: session, activity: nil)] {
            let bar = bar(session)
            await bar.finish(with: SessionStubService(finish: done))
            #expect(bar.session == nil)
            #expect(bar.finished == nil)
        }
    }

    @Test func anInstanceWithoutFinishEndsTheOldWay() async {
        let session = live()
        let bar = bar(session)
        let service = SessionStubService(active: session)
        await bar.finish(with: service)
        #expect(service.calls == ["finish", "active", "end"])
        #expect(bar.session == nil)
        #expect(bar.endError == nil)
    }

    @Test func theOldWayDoesNotEndAnotherSession() async {
        let bar = bar(live())
        let service = SessionStubService(active: live())
        await bar.finish(with: service)
        #expect(service.calls == ["finish", "active"])
        #expect(bar.session == nil)
    }

    @Test func endingTheShownSessionReadsTheBarAgainFirst() async {
        let session = live()
        let bar = TabBarState()
        let service = SessionStubService(finish: finish(session, effort: .unrated))
        let result = await bar.finish(shown: session.id, with: service) { bar.session = session }
        #expect(result == .ended)
        #expect(service.calls == ["finish"])
        #expect(bar.session == nil)
    }

    @Test func aBarWithoutTheShownSessionEndsNothing() async {
        for other in [nil, live()] {
            let bar = TabBarState()
            bar.session = other
            let service = SessionStubService()
            let result = await bar.finish(shown: UUID(), with: service) {}
            #expect(result == .notShown)
            #expect(service.calls.isEmpty)
            #expect(bar.session == other)
        }
    }

    @Test func endingTheShownSessionSaysWhyItFailed() async {
        let session = live()
        let bar = bar(session)
        let result = await bar.finish(shown: session.id, with: SessionStubService(isOffline: true)) {}
        #expect(result == .failed(bar.endError ?? ""))
        #expect(bar.session == session)
    }

    @Test func anotherAccountsStoredSessionIsIgnored() throws {
        let defaults = try #require(UserDefaults(suiteName: "tests-\(UUID().uuidString)"))
        let mine = UUID()
        func store(_ account: UUID?) -> SessionStore {
            SessionStore(partition: "a", accountId: account, defaults: defaults)
        }
        let session = live()
        store(mine).save(session)
        // Saved again before the account is known: still that account's.
        store(nil).save(session)
        #expect(store(mine).load() != nil)
        #expect(store(nil).load() != nil)
        #expect(store(UUID()).load() == nil)

        // Shown after a restart, and dropped once the account turns out to be another.
        let bar = TabBarState()
        bar.restore(from: store(nil))
        #expect(bar.session != nil)
        bar.restore(from: store(UUID()))
        #expect(bar.session == nil)
    }

    @Test func offlineTheSessionStaysAndSaysWhy() async {
        let session = live()
        let bar = bar(session)
        await bar.finish(with: SessionStubService(isOffline: true))
        #expect(bar.session == session)
        #expect(bar.endError != nil)
        await bar.setProject(UUID(), with: SessionStubService(isOffline: true))
        #expect(bar.session == session)
        #expect(bar.sessionNotice != nil)
    }

    @Test func settingTheProjectTakesTheAnswer() async {
        let session = live()
        var answer = session
        answer.project = .set(SessionProject(boulderId: UUID(), wallId: UUID(), name: "Arete", grade: nil))
        let bar = bar(session)
        await bar.setProject(UUID(), with: SessionStubService(answer: answer))
        #expect(bar.session == answer)
        #expect(bar.sessionNotice == nil)
    }

    @Test func aRefusalShowsTheInstancesSentence() async {
        let session = live()
        let bar = bar(session)
        await bar.setProject(UUID(), with: SessionStubService(active: session, failure: .rejected(message: "Another wall.")))
        #expect(bar.session == session)
        #expect(bar.sessionNotice == "Another wall.")
    }

    @Test func aSessionEndedElsewhereGoesWithoutAnError() async {
        let bar = bar(live())
        await bar.setProject(UUID(), with: SessionStubService(active: nil))
        #expect(bar.session == nil)
        #expect(bar.sessionNotice == nil)
    }

    @Test func aSessionStartedElsewhereTakesItsPlace() async {
        let bar = bar(live())
        let other = live()
        await bar.keep(with: SessionStubService(active: other))
        #expect(bar.session == other)
        #expect(bar.sessionNotice == nil)
    }

    @Test func theSessionSurvivesARestartOnItsInstanceOnly() throws {
        let defaults = try #require(UserDefaults(suiteName: "tests-\(UUID().uuidString)"))
        let session = live()
        let first = TabBarState()
        first.restore(from: SessionStore(partition: "a", defaults: defaults))
        first.apply(home: UUID??.none, session: session)
        // Another instance or a moment signed out does not forget it.
        first.reset()

        let second = TabBarState()
        second.restore(from: SessionStore(partition: "b", defaults: defaults))
        #expect(second.session == nil)
        second.restore(from: SessionStore(partition: "a", defaults: defaults))
        #expect(second.session?.id == session.id)
        second.changed(to: nil)
        #expect(SessionStore(partition: "a", defaults: defaults).load() == nil)
    }

    @Test func aStoredSessionPastItsTimeIsNotShown() throws {
        let defaults = try #require(UserDefaults(suiteName: "tests-\(UUID().uuidString)"))
        let store = SessionStore(partition: "a", defaults: defaults)
        var session = live()
        session.closesAt = .now.addingTimeInterval(60)
        store.save(session)
        #expect(store.load() != nil)
        #expect(store.load(now: .now.addingTimeInterval(120)) == nil)
        session.closesAt = nil
        store.save(session)
        #expect(store.load(now: .now.addingTimeInterval(17 * 3_600)) == nil)
    }

    @Test func stillClimbingShowsInTheLastHalfHour() {
        let now = Date.now
        #expect(!SessionClosingNotice.shows(now.addingTimeInterval(3_600), at: now))
        #expect(SessionClosingNotice.shows(now.addingTimeInterval(1_200), at: now))
        #expect(!SessionClosingNotice.shows(now, at: now))
        #expect(!SessionClosingNotice.shows(now.addingTimeInterval(-60), at: now))
    }

    @Test func openLeadsToTheBoulderOverItsList() {
        let wall = UUID()
        let boulder = UUID()
        #expect(WallRequest(wallId: wall, page: .boulders, boulderId: boulder).routes
            == [.wallPage(wallId: wall, page: .boulders), .boulder(wallId: wall, boulderId: boulder)])
    }
}
