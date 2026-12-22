import Foundation
import Testing
@testable import Blocwerk

/// A tapped notification: its page is handed over, and iOS is told so on the main thread. UIKit ends the app otherwise.
@MainActor
struct NotificationDelegateTests {
    @Test func aTapHandsItsPageOverAndFinishesOnTheMainThread() async {
        // Looked at while iOS is told: right after that the app that hosts the tests takes the page.
        let tapped: TappedNotification? = await withCheckedContinuation { answer in
            DispatchQueue.global().async {
                NotificationDelegate.shared.open(path: "/walls/1", instance: "https://push.test") {
                    answer.resume(returning: Thread.isMainThread ? MainActor.assumeIsolated { PushCenter.shared.tapped } : nil)
                }
            }
        }

        #expect(tapped == TappedNotification(path: "/walls/1", instance: "https://push.test"))
    }
}
