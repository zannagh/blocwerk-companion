import Foundation
import Testing
@testable import Blocwerk

struct CaptureLimitsTests {
    private let limits = CaptureLimits()

    private func stats(duration: TimeInterval, bytes: Int64 = 0) -> RecordingStats {
        RecordingStats(frameCount: 1, duration: duration, byteCount: bytes, segmentCount: 1)
    }

    @Test func startsOnlyWithRoomForThirtyMinutes() {
        // 30 minutes at the expected rate, plus the floor.
        let needed = Int64(limits.expectedBytesPerSecond * 1800) + limits.bytesToKeep
        #expect(limits.bytesToStart == needed)
        #expect(limits.bytesToStart == 7_970_000_000)
        #expect(!limits.canStart(freeBytes: needed - 1))
        #expect(limits.canStart(freeBytes: needed))
    }

    @Test func theEstimateFollowsTheVideoBitRate() {
        #expect(VideoWriter.bitRate == 30_000_000)
        #expect(limits.expectedBytesPerSecond == 3_750_000 + 400_000)
    }

    @Test func stopsBelowTheSpaceFloor() {
        #expect(limits.stopReason(freeBytes: 500_000_000, elapsed: 1) == nil)
        #expect(limits.stopReason(freeBytes: 499_999_999, elapsed: 1) == .lowSpace)
    }

    @Test func stopsAtThirtyMinutes() {
        #expect(limits.stopReason(freeBytes: 10_000_000_000, elapsed: 1799.9) == nil)
        #expect(limits.stopReason(freeBytes: 10_000_000_000, elapsed: 1800) == .maximumDuration)
        #expect(CaptureStopReason.maximumDuration.message.contains("30 minute"))
    }

    @Test func aFullLengthScanStaysUnderWhatTheServerTakes() {
        #expect(CaptureLimits.serverBytes == 14 * 1024 * 1024 * 1024)
        #expect(limits.noteBytes == 13 * 1024 * 1024 * 1024)
        #expect(limits.expectedBytesPerSecond * limits.maximumDuration < Double(limits.noteBytes))
    }

    @Test func anUnknownFreeSpaceLeavesOnlyTheTimeLimit() {
        #expect(limits.stopReason(freeBytes: nil, elapsed: 1) == nil)
        #expect(limits.stopReason(freeBytes: nil, elapsed: 1800) == .maximumDuration)
    }

    @Test func timeLeftIsBoundedByTheSpaceAndByTheTimeLimit() {
        let hundredSeconds = 500_000_000 + Int64(limits.expectedBytesPerSecond * 100)
        #expect(limits.remainingDuration(freeBytes: hundredSeconds, elapsed: 0) == 100)
        #expect(limits.remainingDuration(freeBytes: 100_000_000_000, elapsed: 60) == 1740)
        #expect(limits.remainingDuration(freeBytes: 400_000_000, elapsed: 0) == 0)
        #expect(limits.remainingDuration(freeBytes: 100_000_000_000, elapsed: 2000) == 0)
    }

    @Test func saysNothingWhileNoLimitIsNear() {
        #expect(limits.note(freeBytes: 100_000_000_000, stats: stats(duration: 600, bytes: 2_000_000_000)) == nil)
        #expect(limits.note(freeBytes: nil, stats: stats(duration: 1619)) == nil)
    }

    @Test func notesLittleSpaceAtTheMeasuredRate() {
        // Measured: 3 MB a second. 300 MB above the floor last 100 s.
        let recorded = stats(duration: 100, bytes: 300_000_000)
        #expect(limits.bytesPerSecond(of: recorded) == 3_000_000)
        let note = limits.note(freeBytes: 800_000_000, stats: recorded)
        #expect(note == .space(minutes: 2))
        #expect(note?.message == "About 2 minutes of space left. Finish soon, or pause and free up space.")
        // Before ten seconds are recorded, the expected rate counts.
        #expect(limits.bytesPerSecond(of: stats(duration: 5, bytes: 1)) == limits.expectedBytesPerSecond)
    }

    @Test func notesTheLastMinutesBeforeTheCap() {
        #expect(limits.note(freeBytes: 100_000_000_000, stats: stats(duration: 1621)) == .time(minutes: 3))
        #expect(limits.note(freeBytes: nil, stats: stats(duration: 1790)) == .time(minutes: 1))
        #expect(CaptureLimitNote.time(minutes: 1).message.contains("1 minute left before the 30 minute limit"))
    }

    @Test func notesAPackageNearWhatTheServerTakes() {
        let large = stats(duration: 600, bytes: limits.noteBytes)
        #expect(limits.note(freeBytes: 100_000_000_000, stats: large) == .packageSize)
        let below = stats(duration: 600, bytes: limits.noteBytes - 1)
        #expect(limits.note(freeBytes: 100_000_000_000, stats: below) == nil)
    }
}
