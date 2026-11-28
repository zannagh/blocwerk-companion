import UIKit

/// The system relaunches the app to report a background upload that ended while it was away; the handler it hands
/// over is called once the events are delivered.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication, handleEventsForBackgroundURLSession identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        guard identifier == BackgroundUploadTransport.identifier else {
            completionHandler()
            return
        }
        BackgroundUploadTransport.shared.keepForSystem(SystemCompletion(completionHandler))
    }
}
