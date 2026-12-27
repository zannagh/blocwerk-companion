import Foundation
import Synchronization

/// Whether the sample past session of `-bwTabSamples logging` was finished while the app runs (`FixtureActivityService` is
/// rebuilt with every view update): afterwards no past session is open and a start is not refused.
enum FixtureLoggingState {
    private static let finished = Mutex(false)
    private static let times = Mutex<(start: Date, minutes: Int)?>(nil)

    /// The day and length the sample session was changed to, while the app runs.
    static var moved: (start: Date, minutes: Int)? {
        times.withLock { $0 }
    }

    static func move(start: Date, minutes: Int) {
        times.withLock { $0 = (start, minutes) }
    }

    static var isFinished: Bool {
        finished.withLock { $0 }
    }

    static func finish() {
        finished.withLock { $0 = true }
    }

    /// The sample refuses a live start while the sample session is open.
    static var refusesStart: Bool {
        DebugLaunch.tabSamples?.contains("logging") == true && !isFinished
    }

    static let refusal = APIError.rejected(message: "You are still logging a past session. Finish that first.")
}
