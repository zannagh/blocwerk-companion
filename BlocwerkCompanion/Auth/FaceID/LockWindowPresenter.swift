import SwiftUI
import UIKit

/// Shows the lock in a window of its own, above everything the app presents: sheets, full-screen covers, alerts and
/// confirmation dialogs all stay behind it, and so does the keyboard's input. It also covers the app the moment it
/// resigns active, so the app switcher's snapshot shows no content.
@MainActor
final class LockWindowPresenter {
    private let lock: AppLock
    private let style: () -> UIUserInterfaceStyle
    private var window: UIWindow?

    init(lock: AppLock, style: @escaping () -> UIUserInterfaceStyle) {
        self.lock = lock
        self.style = style
        let center = NotificationCenter.default
        // The presenter lives as long as the app, so the observers are never removed.
        center.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.activity(false) }
        }
        center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.activity(true) }
        }
    }

    /// Shows or hides the window to match the lock's state.
    func refresh() {
        if lock.showsCover {
            show()
        } else {
            hide()
        }
    }

    private func activity(_ active: Bool) {
        lock.setActive(active)
        refresh()
    }

    private func show() {
        guard window == nil, let scene = Self.scene else {
            return
        }
        // Whatever is being typed goes away with the keyboard.
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        let cover = UIWindow(windowScene: scene)
        cover.windowLevel = UIWindow.Level.alert + 1
        cover.overrideUserInterfaceStyle = style()
        let host = UIHostingController(rootView: AppLockView(lock: lock))
        host.view.backgroundColor = .clear
        cover.rootViewController = host
        cover.isHidden = false
        window = cover
    }

    private func hide() {
        window?.isHidden = true
        window = nil
    }

    private static var scene: UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    }
}
