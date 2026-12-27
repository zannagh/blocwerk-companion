import Foundation
import Testing
@testable import Blocwerk

/// Ticks into a past session open for logging: which boulders name it, how the line above the buttons reads, a tick in the
/// queue, and the gym as it was that day.
@MainActor
struct PastTickTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000f0a1")!
    private nonisolated static let wall = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!
    private nonisolated static let section = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000c001")!
    private nonisolated static let hung = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000b001")!
    private nonisolated static let later = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000b002")!
    private static let start = Date(timeIntervalSince1970: 1_798_114_860)

    private func open(gymId: UUID? = gym, wallId: UUID? = nil, activityId: UUID? = nil) -> ClimbingSession {
        ClimbingSession(
            id: UUID(), wallId: wallId, startedAt: Self.start, endedAt: Self.start.addingTimeInterval(5_400),
            gymId: gymId, gymName: "Old Sawmill", loggingOpenedAt: .now, activityId: activityId)
    }

    private func bouldersOfThatDay() -> GymDay {
        GymDay(day: CalendarDay(year: 2026, month: 12, day: 24), sections: [
            GymDaySection(id: Self.section, name: "Cave", boulders: [
                GymDayBoulder(
                    id: Self.hung, name: "Green", grade: "6A", holdColor: "green", setOn: CalendarDay(year: 2026, month: 12, day: 20),
                    place: nil, isGone: true, loggedThatDay: .send),
                GymDayBoulder(
                    id: UUID(), name: "Blue", grade: "6C", holdColor: "blue", setOn: CalendarDay(year: 2026, month: 12, day: 22),
                    place: nil, isGone: false),
            ]),
        ])
    }

    /// The gym service of an instance that answers `GET /gyms/{id}/day` with that day.
    private func dayGyms(_ day: GymDay) -> APIGymService {
        let answer = (try? JSONEncoder().encode(day)) ?? Data()
        let (session, base) = StubURLProtocol.session { _ in (200, answer) }
        return APIGymService(client: APIClient(baseURL: base, session: session))
    }

    // MARK: Where a tick goes

    @Test func aWallBoulderOfTheSessionsWallNamesItAndAnotherWallCountsForToday() {
        let store = OpenPastSession()
        #expect(store.target(wallId: Self.wall, boulderId: UUID()) == nil, "no past session: nothing to say")
        let onWall = open(gymId: nil, wallId: Self.wall)
        store.opened(onWall)
        #expect(store.target(wallId: Self.wall, boulderId: UUID()) == .session(onWall))
        #expect(store.target(wallId: UUID(), boulderId: UUID()) == .today(onWall))
        #expect(store.target(gymId: Self.gym, boulderId: UUID()) == .today(onWall))
    }

    @Test func aGymBoulderNamesTheSessionOnlyInItsGymAndWhenItHungThatDay() async {
        let store = OpenPastSession()
        let session = open()
        store.opened(session)
        #expect(store.target(gymId: Self.gym, boulderId: Self.later) == .session(session), "the day is not read yet")
        #expect(store.target(gymId: UUID(), boulderId: Self.hung) == .today(session))
        let day = bouldersOfThatDay()
        await store.readDay(using: dayGyms(day), zone: .gmt)
        #expect(store.day(of: Self.gym) == day && store.day(of: UUID()) == nil)
        #expect(store.target(gymId: Self.gym, boulderId: Self.hung) == .session(session))
        #expect(store.target(gymId: Self.gym, boulderId: Self.later) == .today(session))
    }

    @Test func theLinesAboveTheButtons() {
        let session = open()
        #expect(PastTickTarget.session(session).line == "Ticks go to Thu 24 Dec")
        #expect(PastTickTarget.today(session).line == "Counts for today, not for Thu 24 Dec")
        #expect(PastTickTarget.session(session).sessionId == session.id && PastTickTarget.today(session).sessionId == nil)
    }

    @Test func theDayOfAnotherSessionIsNotKept() async {
        let store = OpenPastSession()
        store.opened(open())
        await store.readDay(using: dayGyms(bouldersOfThatDay()), zone: .gmt)
        store.opened(open())
        #expect(store.gymDay == nil)
    }

    // MARK: The queue

    private func request(_ action: MarkAction) -> MarkRequest {
        MarkRequest(QueuedMark(wallId: UUID(), boulderId: UUID(), action: action))
    }

    @Test func aTickIntoAPastSessionNamesItAndSendsNoTime() {
        let id = UUID()
        let body = request(.logAttempt(type: .send, requestId: UUID(), at: .now, pastSessionId: id)).body ?? [:]
        #expect(body["pastSessionId"] == .string(WallPaths.id(id)))
        #expect(body["timestamp"] == nil, "the instance refuses both together")
        let today = request(.logAttempt(type: .send, requestId: UUID(), at: .now)).body ?? [:]
        #expect(today["pastSessionId"] == nil && today["timestamp"] != nil)
    }

    @Test func aWaitingTickKeepsItsSessionAfterARestart() throws {
        let id = UUID()
        let mark = QueuedMark(
            wallId: UUID(), boulderId: UUID(), action: .logAttempt(type: .flash, requestId: UUID(), at: .now, pastSessionId: id))
        let stored = try JSONDecoder().decode(QueuedMark.self, from: JSONEncoder().encode(mark))
        #expect(stored.action == mark.action)
        guard case .logAttempt(_, _, _, _, let kept) = stored.action else {
            Issue.record("not a tick")
            return
        }
        #expect(kept == id)
    }

    @Test func aTickQueuedBeforeThisLoadsWithoutASession() throws {
        let stored = #"""
            {"id":"11111111-1111-1111-1111-111111111111","wallId":"22222222-2222-2222-2222-222222222222",
            "boulderId":"33333333-3333-3333-3333-333333333333","createdAt":802000000,
            "action":{"logAttempt":{"type":"Send","requestId":"44444444-4444-4444-4444-444444444444","at":802000000}}}
            """#
        let mark = try JSONDecoder().decode(QueuedMark.self, from: Data(stored.utf8))
        guard case .logAttempt(_, _, _, _, let session) = mark.action else {
            Issue.record("not a tick")
            return
        }
        #expect(session == nil)
    }

    // MARK: The gym as it was

    @Test func theSectionsCountWhatHungThatDay() {
        let empty = GymSection(id: UUID(), name: "Slab", boulderCount: 9, lastSet: CalendarDay(year: 2026, month: 12, day: 26), holdColors: ["red"])
        let now = GymSection(id: Self.section, name: "Cave", boulderCount: 30, lastSet: CalendarDay(year: 2026, month: 12, day: 26), holdColors: ["red"])
        let then = bouldersOfThatDay().sections(from: [now, empty])
        #expect(then[0].boulderCount == 2 && then[0].lastSet == CalendarDay(year: 2026, month: 12, day: 22))
        #expect(then[0].holdColors == SectionColor.keys.filter { ["green", "blue"].contains($0) })
        #expect(then[1].boulderCount == 0 && then[1].lastSet == nil && then[1].holdColors.isEmpty)
    }

    @Test func theMapDrawsThoseBouldersWithTheirStylesAndMarks() {
        let day = bouldersOfThatDay()
        let styled = SectionTags(styles: ["crimpy"])
        let dots = day.mapBoulders(tags: [Self.hung: styled])
        #expect(dots.map(\.name) == ["Green", "Blue"] && dots[0].myBest == .send && dots[0].tags == styled && dots[1].tags == nil)
    }

    @Test func aSectionPageListsThemLatestSetFirstWithoutAnArchive() {
        let now = SectionBoulders(id: Self.section, name: "Cave", isClosed: false, hasArchive: true, boulders: [], mayAdd: true)
        let page = bouldersOfThatDay().section(Self.section, named: now)
        #expect(page.boulders.map(\.name) == ["Blue", "Green"] && !page.hasArchive && page.mayAdd == nil)
        #expect(page.boulders.last?.myBest == .send)
    }
}
