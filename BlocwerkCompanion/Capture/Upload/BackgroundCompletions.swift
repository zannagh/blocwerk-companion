import Foundation
import Synchronization

/// The completion handlers the system hands over when it wakes the app for a background session, one per session
/// identifier. Stored before the session is made (its events may be delivered as soon as it exists), taken once when
/// they are delivered. A second wake for the same session while one waits calls the older handler first, so each is
/// called exactly once.
enum BackgroundCompletions {
    private static let handlers = Mutex<[String: SystemCompletion]>([:])

    static func store(_ completion: SystemCompletion, for identifier: String) {
        let older = handlers.withLock { $0.updateValue(completion, forKey: identifier) }
        if let older {
            DispatchQueue.main.async { older.call() }
        }
    }

    /// Calls the waiting handler of `identifier` on the main thread, if there is one; answers whether there was.
    @discardableResult
    static func finish(_ identifier: String) -> Bool {
        guard let completion = handlers.withLock({ $0.removeValue(forKey: identifier) }) else {
            return false
        }
        DispatchQueue.main.async { completion.call() }
        return true
    }
}
