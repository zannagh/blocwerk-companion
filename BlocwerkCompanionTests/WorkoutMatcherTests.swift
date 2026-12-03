import Foundation
import Testing
@testable import Blocwerk

struct WorkoutMatcherTests {
    private func updates(
        _ activities: [HealthSyncActivity], _ workouts: [HealthWorkout],
        memory: HealthMemoryState = HealthMemoryState(), open: Date? = nil
    ) -> [HealthTimeUpdate] {
        WorkoutMatcher.updates(activities: activities, workouts: workouts, memory: memory, openSessionStart: open).map(\.update)
    }

    @Test func aWorkoutAlwaysSetsTheTimes_howeverFarItMovesThem() {
        let activity = HealthTestData.activity(from: 200, to: 170)
        let workout = HealthTestData.workout(from: 320, to: 60, effort: 7)

        let sent = updates([activity], [workout])

        #expect(sent == [HealthTimeUpdate(activityId: activity.id, revision: 1, start: workout.start, end: workout.end, effort: 7)])
    }

    @Test func lessThanHalfOverlap_isNoMatch() {
        #expect(updates([HealthTestData.activity(from: 200, to: 100)], [HealthTestData.workout(from: 130, to: 20)]).isEmpty)
    }

    @Test func aSingleLoggedClimb_hasToLieInsideTheWorkout() {
        let activity = HealthTestData.activity(from: 100, to: 100, source: "Events")

        #expect(updates([activity], [HealthTestData.workout(from: 130, to: 40)]).count == 1)
        #expect(updates([activity], [HealthTestData.workout(from: 90, to: 40)]).isEmpty)
    }

    @Test func workoutsCloseTogether_areOneVisit_farApartAreAChoice() {
        let activity = HealthTestData.activity(from: 300, to: 60)
        let first = HealthTestData.workout(from: 300, to: 200)

        let joined = updates([activity], [first, HealthTestData.workout(from: 180, to: 60)])
        #expect(joined.map(\.start) == [first.start])
        #expect(joined.map(\.end) == [HealthTestData.ago(60)])
        #expect(updates([activity], [first, HealthTestData.workout(from: 150, to: 60)]).isEmpty)
    }

    @Test func aWorkoutFittingTwoActivities_isLeftAlone() {
        let activities = [HealthTestData.activity(from: 300, to: 240), HealthTestData.activity(from: 120, to: 60)]

        #expect(updates(activities, [HealthTestData.workout(from: 300, to: 60)]).isEmpty)
    }

    @Test func typedLengths_gymImports_andTheOpenSession_areLeftAlone() {
        let workout = HealthTestData.workout(from: 100, to: 40)

        #expect(updates([HealthTestData.activity(from: 100, to: 40, typed: true)], [workout]).isEmpty)
        #expect(updates([HealthTestData.activity(from: 100, to: 40, gym: true)], [workout]).isEmpty)
        #expect(updates([HealthTestData.activity(from: 100, to: 40)], [workout], open: HealthTestData.ago(110)).isEmpty)
        #expect(updates([HealthTestData.activity(from: 100, to: 40)], [workout], open: HealthTestData.ago(10)).count == 1)
    }

    @Test func anUndoneWorkout_isNotAppliedAgain() {
        let workout = HealthTestData.workout(from: 100, to: 40)
        let memory = HealthMemoryState(isOn: true, declined: [workout.id])

        #expect(updates([HealthTestData.activity(from: 100, to: 40)], [workout], memory: memory).isEmpty)
    }

    @Test func undoingOneOfTwoWorkouts_doesNotApplyTheOther() {
        let activity = HealthTestData.activity(from: 300, to: 60)
        let first = HealthTestData.workout(from: 300, to: 200)
        let memory = HealthMemoryState(isOn: true, declined: [first.id])

        #expect(updates([activity], [first, HealthTestData.workout(from: 150, to: 60)], memory: memory).isEmpty)
    }

    @Test func anUnreadableRating_leavesTheStoredOne() {
        var workout = HealthTestData.workout(from: 100, to: 40)
        workout.effortUnreadable = true
        let stored = HealthTestData.activity(from: 100, to: 40, source: "Health", effort: 5, effortSource: "Health")
        let moved = HealthTestData.activity(from: 90, to: 50, source: "Health", effort: 5, effortSource: "Health")

        #expect(updates([stored], [workout]).isEmpty)
        #expect(updates([moved], [workout]).map(\.effort) == [5])
    }

    @Test func whatIsAlreadyStored_isNotSentAgain() {
        let workout = HealthTestData.workout(from: 100, to: 40, effort: 5)
        let stored = HealthTestData.activity(from: 100, to: 40, source: "Health", effort: 5, effortSource: "Health")
        let rated = HealthTestData.activity(from: 100, to: 40, source: "Health", effort: 2, effortSource: "User")
        let cleared = HealthTestData.activity(from: 100, to: 40, source: "Health")

        #expect(updates([stored], [workout]).isEmpty)
        #expect(updates([rated], [workout]).isEmpty)
        #expect(updates([cleared], [workout]).count == 1)
        #expect(updates([cleared], [workout], memory: HealthMemoryState(isOn: true, sentEfforts: [workout.id])).isEmpty)
    }
}
