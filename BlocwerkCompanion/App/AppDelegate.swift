import UIKit

/// The system relaunches the app to report a background upload (a photo, a clip or a scan file) that ended while it
/// was away; the handler it hands over is called once the events are delivered.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication, handleEventsForBackgroundURLSession identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        switch identifier {
        case BackgroundUploadTransport.identifier:
            BackgroundUploadTransport.shared.keepForSystem(SystemCompletion(completionHandler))
        case URLSessionScanTasks.identifier:
            // A scan file ended while the app was away. Nothing to record: the next begin asks the instance what it
            // holds, and the commit follows when the app is open again. The handler is stored before the session is
            // made, which may deliver its events at once.
            BackgroundCompletions.store(SystemCompletion(completionHandler), for: identifier)
            _ = URLSessionScanTasks.shared
        default:
            completionHandler()
        }
    }
}
