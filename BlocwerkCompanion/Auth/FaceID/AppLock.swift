import Foundation
import Observation
import SwiftUI

/// The Face ID lock: when it is armed the app opens locked, and locks again when it comes back to the foreground after
/// more than `timeout` seconds away. Nothing of the app shows while it is locked.
@MainActor
@Observable
final class AppLock {
    /// How long the app can be away before it asks again.
    static let timeout: TimeInterval = 60

    private(set) var isArmed: Bool
    private(set) var isLocked: Bool
    /// Why the last attempt did not unlock.
    private(set) var failure: String?
    private(set) var isChecking = false
    /// False from the moment the app resigns active (app switcher, Control Center, a call) until it is active again.
    private(set) var isActive = true

    let authenticator: any BiometricAuthenticating
    private var backgroundedAt: Date?

    init(armed: Bool, authenticator: any BiometricAuthenticating) {
        isArmed = armed
        isLocked = armed
        self.authenticator = authenticator
    }

    /// Whether the cover shows: while locked, and while the app is not active (so the app switcher shows no content).
    var showsCover: Bool {
        isLocked || (isArmed && !isActive)
    }

    func setActive(_ active: Bool) {
        isActive = active
    }

    func arm() {
        isArmed = true
    }

    func disarm() {
        isArmed = false
        isLocked = false
        failure = nil
        BiometricContext.shared.clear()
    }

    func unlock() async {
        guard isLocked, !isChecking else {
            return
        }
        isChecking = true
        defer { isChecking = false }
        switch await authenticator.authenticate(reason: "Unlock Blocwerk") {
        case .success(let context):
            BiometricContext.shared.current = context
            failure = nil
            isLocked = false
        case .failure(let message):
            failure = message
        }
    }

    func lock() {
        guard isArmed else {
            return
        }
        BiometricContext.shared.clear()
        isLocked = true
    }

    /// The app went to the background or came back: locks after a long enough time away.
    func scenePhaseChanged(_ phase: ScenePhase, now: Date = .now) {
        switch phase {
        case .background:
            backgroundedAt = now
        case .active:
            if isArmed, !isLocked, let left = backgroundedAt, now.timeIntervalSince(left) > Self.timeout {
                lock()
            }
            backgroundedAt = nil
        default:
            break
        }
    }
}
