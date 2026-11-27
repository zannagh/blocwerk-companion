import UIKit

/// Asks iOS for time to finish work while the app goes to the background.
@MainActor
final class BackgroundActivity {
    private var identifier = UIBackgroundTaskIdentifier.invalid

    /// - Parameter onExpiry: called when the time is nearly over; has to cut the work short.
    init(name: String, onExpiry: @escaping @MainActor @Sendable () -> Void) {
        identifier = UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
            onExpiry()
            // iOS ends the app if the task is still open after this handler.
            self?.end()
        }
    }

    func end() {
        guard identifier != .invalid else {
            return
        }
        UIApplication.shared.endBackgroundTask(identifier)
        identifier = .invalid
    }
}
