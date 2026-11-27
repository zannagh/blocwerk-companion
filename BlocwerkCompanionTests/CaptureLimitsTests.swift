import Foundation
import Testing
@testable import Blocwerk

struct CaptureLimitsTests {
    private let limits = CaptureLimits()

    @Test func startsOnlyWithThreeGigabytesFree() {
        #expect(!limits.canStart(freeBytes: 2_999_999_999))
        #expect(limits.canStart(freeBytes: 3_000_000_000))
    }

    @Test func stopsBelowTheSpaceFloor() {
        #expect(limits.stopReason(freeBytes: 500_000_000, elapsed: 1) == nil)
        #expect(limits.stopReason(freeBytes: 499_999_999, elapsed: 1) == .lowSpace)
    }

    @Test func stopsAtTenMinutes() {
        #expect(limits.stopReason(freeBytes: 10_000_000_000, elapsed: 599.9) == nil)
        #expect(limits.stopReason(freeBytes: 10_000_000_000, elapsed: 600) == .maximumDuration)
    }

    @Test func anUnknownFreeSpaceLeavesOnlyTheTimeLimit() {
        #expect(limits.stopReason(freeBytes: nil, elapsed: 1) == nil)
        #expect(limits.stopReason(freeBytes: nil, elapsed: 600) == .maximumDuration)
    }

    @Test func timeLeftIsBoundedByTheSpaceAndByTheTimeLimit() {
        #expect(limits.remainingDuration(freeBytes: 950_000_000, elapsed: 0) == 100)
        #expect(limits.remainingDuration(freeBytes: 100_000_000_000, elapsed: 60) == 540)
        #expect(limits.remainingDuration(freeBytes: 400_000_000, elapsed: 0) == 0)
        #expect(limits.remainingDuration(freeBytes: 100_000_000_000, elapsed: 700) == 0)
    }
}
