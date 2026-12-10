import UserNotifications

/// Shows a notification as a banner while the app is open, and hands a tapped one's page to `PushCenter`.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let shared = NotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let userInfo = response.notification.request.content.userInfo
        let path = userInfo["url"] as? String
        let instance = userInfo["instance"] as? String
        await MainActor.run {
            PushCenter.shared.open(path: path, instance: instance)
        }
    }
}
