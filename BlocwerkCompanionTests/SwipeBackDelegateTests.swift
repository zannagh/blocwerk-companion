import Testing
import UIKit
@testable import Blocwerk

@MainActor
struct SwipeBackDelegateTests {
    @Test func oneDelegatePerNavigationControllerKeptByIt() throws {
        let navigation = UINavigationController(rootViewController: UIViewController())
        navigation.pushViewController(UIViewController(), animated: false)
        SwipeBackDelegate.install(on: navigation)
        let pop = try #require(navigation.interactivePopGestureRecognizer)
        // Nothing else holds the delegate: it is still there because the controller keeps it.
        let first = try #require(pop.delegate as? SwipeBackDelegate)
        SwipeBackDelegate.install(on: navigation)
        #expect(pop.delegate === first)
        #expect(pop.isEnabled)
        #expect(first.navigation === navigation)
        #expect(first.gestureRecognizerShouldBegin(pop))
        navigation.popViewController(animated: false)
        #expect(!first.gestureRecognizerShouldBegin(pop))
    }
}
