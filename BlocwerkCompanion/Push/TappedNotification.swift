import Foundation

/// A tapped notification's `url` and `instance` as the server sent them; `NotificationTap` turns them into a page.
struct TappedNotification: Equatable {
    let path: String?
    let instance: String?
}
