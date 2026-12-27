import Foundation

/// Sample activity for screenshots and previews (`-bwActivityFixtures YES`): nothing is saved, except that a deleted
/// activity stays gone while the app runs (`ActivityFixtureDeletions`).
struct FixtureActivityService: ActivityService {
    var hasActiveSession = false
    /// The session that is open, when it is not the one on the sample wall.
    var active: ClimbingSession? = nil
    var now = Date.now

    var cacheIdentity: String { "fixture" }

    func progression() async throws -> Progression {
        ActivityFixtures.progression(now: now)
    }

    func activities() async throws -> [ActivitySummary] {
        ActivityFixtures.activities(now: now).filter { ActivityFixtureDeletions.keeps($0.id) }
    }

    func activity(_ id: UUID) async throws -> ActivityDetail? {
        ActivityFixtures.detail(of: id, now: now)
    }

    func grid() async throws -> [DayActivity] {
        ActivityFixtures.grid(today: CalendarDay.today(now: now))
    }

    /// A history from 2019 on, beyond the 260-week grid.
    func activityYears() async throws -> [Int]? {
        Array(2019...CalendarDay.today(now: now).year)
    }

    func grid(year: Int) async throws -> [DayActivity] {
        ActivityFixtures.grid(today: CalendarDay(year: year, month: 12, day: 31)).filter { $0.date.year == year }
    }

    func activeSession() async throws -> ClimbingSession? {
        if let active {
            return active
        }
        return hasActiveSession
            ? ClimbingSession(id: ActivityFixtures.sessionId, wallId: ActivityFixtures.wallId, startedAt: now.addingTimeInterval(-2_400), endedAt: nil, wallName: "Home Wall")
            : nil
    }

    func startSession(wallId: UUID) async throws -> ClimbingSession {
        if FixtureLoggingState.refusesStart {
            throw FixtureLoggingState.refusal
        }
        return ClimbingSession(id: ActivityFixtures.sessionId, wallId: wallId, startedAt: now, endedAt: nil, wallName: "Home Wall")
    }

    func endSession() async throws {}

    func day(_ day: CalendarDay) async throws -> DayResponse? {
        if DebugLaunch.tabSamples?.contains("grades") == true || DebugLaunch.tabSamples?.contains("logging") == true {
            let climbs = [("6A+", "Flash", 1), ("6B", "Send", 3), ("6C", "Attempt", 2)].map {
                BoulderAttemptSummary(boulderName: $0.0, grade: $0.0, bestResult: $0.1, attemptCount: $0.2)
            }
            return DayResponse(date: day, boulders: climbs, hangboard: [], pullups: [], sessionDurationMinutes: 40)
        }
        let activities = ActivityFixtures.activities(now: now).filter { $0.date == day }
        let details = activities.compactMap { ActivityFixtures.detail(of: $0.id, now: now) }
        let summary = DaySummary(day: day, details: details)
        return DayResponse(
            date: day, boulders: summary.boulders, hangboard: summary.hangboard, pullups: summary.pullups,
            sessionDurationMinutes: summary.durationMinutes)
    }

    func setProgression(windowDays: Int?, groupBy: String?) async throws -> Progression {
        let base = ActivityFixtures.progression(now: now)
        return Progression(
            boulderScore: base.boulderScore, boulderGrade: base.boulderGrade, trainingScore: base.trainingScore,
            windowDays: windowDays ?? base.windowDays, groupBy: groupBy ?? base.groupBy, buckets: base.buckets)
    }

    func setDuration(_ id: UUID, minutes: Int) async throws -> ActivityDetail {
        guard let detail = ActivityFixtures.detail(of: id, now: now) else {
            throw APIError.status(404)
        }
        return ActivityDetail(
            id: detail.id, startedAt: detail.startedAt, durationMinutes: minutes, durationIsManual: true,
            boulders: detail.boulders, hangboard: detail.hangboard, pullups: detail.pullups, wallName: detail.wallName,
            effort: detail.effort)
    }

    func setEffort(_ id: UUID, rating: Int?) async throws {}

    func walls() async throws -> [MeWall] {
        let home = MeWall(
            id: ActivityFixtures.wallId, name: "Home Wall", memberCount: 4, hasPhoto: false, photoSha: nil, isOwner: true)
        // `-bwTabSamples walls`: a second one, shared, so that a past session has a wall to pick.
        guard DebugLaunch.tabSamples?.contains("walls") == true else {
            return [home]
        }
        let shared = MeWall(
            id: UUID(), name: "Lena's spray wall", memberCount: 2, hasPhoto: false, photoSha: nil, isOwner: false)
        return [home, shared]
    }

    func saveHangboard(_ request: SaveHangboardRequest) async throws {}
    func savePullups(_ request: SavePullupRequest) async throws {}
    func saveTraining(_ kind: TrainingKind, key: UUID, soFar request: TrainingSoFarRequest) async throws -> UUID { key }
    func throwAwayTraining(_ kind: TrainingKind, key: UUID) async throws {}
    func deleteHangboard(_ id: UUID) async throws {}
    func deletePullups(_ id: UUID) async throws {}
    func deleteActivity(_ id: UUID) async throws {
        ActivityFixtureDeletions.delete(id)
    }
}
