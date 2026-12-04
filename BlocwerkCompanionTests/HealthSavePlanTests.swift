import Foundation
import Testing
@testable import Blocwerk

struct HealthSavePlanTests {
    @Test(arguments: [
        HealthSaveWorld.session(gym: true),
        HealthSaveWorld.session(source: "Events"),
        HealthSaveWorld.session(source: "Health"),
        HealthSaveWorld.session(from: 49, to: 40),
        HealthSaveWorld.session(typed: 9),
        HealthSaveWorld.session(from: 1_600, to: 40),
        HealthSaveWorld.session(boulders: 0, hangboard: 2),
        HealthSaveWorld.session(boulders: 0, pullups: 1),
    ])
    func theSkipList(activity: HealthSyncActivity) {
        #expect(step(activity) == .skip)
    }

    @Test func aSessionWithoutClimbs_andOneWithHangboardToo_areWritten() {
        let expected = HealthSaveStep.write(DateInterval(start: HealthTestData.ago(100), end: HealthTestData.ago(40)))

        #expect(step(HealthSaveWorld.session(boulders: 0)) == expected)
        #expect(step(HealthSaveWorld.session(hangboard: 1)) == expected)
        #expect(step(HealthSaveWorld.session(from: 50)) == .write(DateInterval(start: HealthTestData.ago(50), duration: 600)))
    }

    @Test func itWaitsFifteenMinutesAfterTheEnd() {
        #expect(step(HealthSaveWorld.session(to: 14)) == .wait(HealthTestData.ago(-1)))
        #expect(step(HealthSaveWorld.session(to: 15)) == .write(DateInterval(start: HealthTestData.ago(100), end: HealthTestData.ago(15))))
        #expect(step(HealthSaveWorld.session(typed: 95)) == .wait(HealthTestData.ago(-10)))
    }

    @Test func anOpenSessionOfTheActivity_orMissingCounts_wait() {
        #expect(step(HealthSaveWorld.session(), open: HealthTestData.ago(60)) == .wait(nil))
        #expect(step(HealthSaveWorld.session(), open: HealthTestData.ago(10)) != .wait(nil))
        #expect(step(HealthSaveWorld.session(boulders: nil)) == .wait(nil))
    }

    @Test func aTypedLengthCountsFromTheStart() {
        #expect(step(HealthSaveWorld.session(typed: 30)) == .write(DateInterval(start: HealthTestData.ago(100), duration: 1_800)))
    }

    @Test func onlyTheClimbersOwnRatingIsTaken() {
        #expect(HealthSavePlan.effort(of: HealthSaveWorld.session(effort: 7)) == 7)
        #expect(HealthSavePlan.effort(of: HealthSaveWorld.session(effort: 7, effortSource: "Health")) == nil)
        #expect(HealthSavePlan.effort(of: HealthSaveWorld.session(effort: 11)) == nil)
    }

    @Test func theMark_roundTripsAndHidesTheAddress() {
        let sync = HealthSyncID(instance: WallCaches.partition(for: URL(string: "https://wall.example")!), activity: UUID())

        #expect(HealthSyncID(sync.text) == sync)
        #expect(!sync.text.contains("wall.example"))
        #expect(HealthSyncID("blocwerk:a") == nil && HealthSyncID("other:a:\(UUID())") == nil)
        #expect(HealthSyncID.isMarked(sync.text) && !HealthSyncID.isMarked(nil) && !HealthSyncID.isMarked("strava:1"))
    }

    private func step(_ activity: HealthSyncActivity, open: Date? = nil) -> HealthSaveStep {
        HealthSavePlan.step(for: activity, now: HealthTestData.now, openSessionStart: open)
    }
}
