import UserNotifications

/// Shows a notification as a banner while the app is open, and hands a tapped one's page to `PushCenter`.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let shared = NotificationDelegate()

    // Both take the completion handler: the `async` forms call it off the main thread, and for a tapped notification UIKit
    // ends the app then.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        open(path: userInfo["url"] as? String, instance: userInfo["instance"] as? String, completionHandler: completionHandler)
    }

    /// Hands the page over and says so to iOS, both on the main thread, whichever one this is called on.
    func open(path: String?, instance: String?, completionHandler: @escaping () -> Void) {
        // iOS hands it over to be called once, from any thread.
        nonisolated(unsafe) let done = completionHandler
        Task { @MainActor in
            PushCenter.shared.open(path: path, instance: instance)
            done()
        }
    }
}
