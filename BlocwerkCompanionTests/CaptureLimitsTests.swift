import Foundation
import Testing
@testable import Blocwerk

struct CaptureLimitsTests {
    private let limits = CaptureLimits()

    @Test func startsOnlyWithRoomForTenMinutes() {
        #expect(!limits.canStart(freeBytes: 4_499_999_999))
        #expect(limits.canStart(freeBytes: 4_500_000_000))
        // Ten minutes at the expected rate, plus the floor, fit in what starting asks for.
        let tenMinutes = limits.expectedBytesPerSecond * 600 + Double(limits.bytesToKeep)
        #expect(tenMinutes <= Double(limits.bytesToStart))
    }

    @Test func theEstimateFollowsTheVideoBitRate() {
        #expect(VideoWriter.bitRate == 45_000_000)
        #expect(limits.expectedBytesPerSecond == 5_625_000 + 750_000)
    }

    @Test func stopsBelowTheSpaceFloor() {
        #expect(limits.stopReason(freeBytes: 500_000_000, elapsed: 1) == nil)
        #expect(limits.stopReason(freeBytes: 499_999_999, elapsed: 1) == .lowSpace)
    }

    @Test func stopsAtFifteenMinutes() {
        #expect(limits.stopReason(freeBytes: 10_000_000_000, elapsed: 899.9) == nil)
        #expect(limits.stopReason(freeBytes: 10_000_000_000, elapsed: 900) == .maximumDuration)
    }

    @Test func warnsPastWhatTodaysServerTakes() {
        #expect(!limits.isPastServerLimit(elapsed: 659))
        #expect(limits.isPastServerLimit(elapsed: 660))
        // 11 minutes at the expected rate stay under the server's 4 GiB.
        #expect(limits.expectedBytesPerSecond * limits.serverDuration < 4 * 1024 * 1024 * 1024)
    }

    @Test func anUnknownFreeSpaceLeavesOnlyTheTimeLimit() {
        #expect(limits.stopReason(freeBytes: nil, elapsed: 1) == nil)
        #expect(limits.stopReason(freeBytes: nil, elapsed: 900) == .maximumDuration)
    }

    @Test func timeLeftIsBoundedByTheSpaceAndByTheTimeLimit() {
        let hundredSeconds = 500_000_000 + Int64(limits.expectedBytesPerSecond * 100)
        #expect(limits.remainingDuration(freeBytes: hundredSeconds, elapsed: 0) == 100)
        #expect(limits.remainingDuration(freeBytes: 100_000_000_000, elapsed: 60) == 840)
        #expect(limits.remainingDuration(freeBytes: 400_000_000, elapsed: 0) == 0)
        #expect(limits.remainingDuration(freeBytes: 100_000_000_000, elapsed: 1000) == 0)
    }
}
