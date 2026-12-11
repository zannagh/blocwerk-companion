import Foundation
import Observation
import UIKit
import UserNotifications

/// This iPhone's notifications: iOS's permission, the device token, and its registration with the active instance.
///
/// The token is sent (`PUT /api/v1/me/devices/apns`) when notifications are allowed and on for this iPhone, the app is
/// signed in, and the token or key changed since the last send (or a week passed). Turning them off here removes it
/// from every instance it went to, signing out from that instance (`DELETE`). A tapped notification lands in `tapped`
/// for `RootView` to open.
@MainActor
@Observable
final class PushCenter {
    static let shared = PushCenter()

    private static let offKey = "pushOffOnThisDevice"

    /// iOS's answer for this app.
    var authorization: UNAuthorizationStatus = .notDetermined
    /// The current device token in hex, once iOS handed one over.
    var token: String?
    /// The notification the user tapped, as sent, until `RootView` takes it (and resolves its instance).
    var tapped: TappedNotification?
    /// The in-app offer to turn notifications on is showing.
    var offersPermission = false
    /// Turned off for this iPhone in the app, whatever iOS allows.
    var isOffOnThisDevice: Bool {
        didSet { defaults.set(isOffOnThisDevice, forKey: Self.offKey) }
    }

    @ObservationIgnored var memory = PushRegistrationMemory()
    @ObservationIgnored var policy = PushPromptPolicy()
    /// How long sign-out waits for the token's removal; the revoked key stops the instance's pushes anyway.
    @ObservationIgnored var signOutWait: Duration = .seconds(5)
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isOffOnThisDevice = defaults.bool(forKey: Self.offKey)
    }

    /// Allowed by iOS (provisional counts) and not turned off here.
    var isOn: Bool {
        !isOffOnThisDevice && [.authorized, .provisional, .ephemeral].contains(authorization)
    }

    /// Reads iOS's answer again and asks for a token when notifications are on.
    func refresh() async {
        authorization = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        if isOn {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }

    /// Shows iOS's own question (after the in-app offer or from the settings). True when allowed.
    @discardableResult
    func requestPermission() async -> Bool {
        offersPermission = false
        isOffOnThisDevice = false
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        await refresh()
        return isOn
    }

    /// Something worth hearing back about happened: offer notifications if the policy allows it now.
    func noteMeaningfulAction() {
        guard !offersPermission else {
            return
        }
        Task {
            await refresh()
            // A moment later, so a closing editor sheet is gone before the offer comes up.
            try? await Task.sleep(for: .seconds(1))
            if policy.shouldOffer(systemNotAskedYet: authorization == .notDetermined) {
                offersPermission = true
            }
        }
    }

    /// "Not now" on the in-app offer.
    func declineOffer() {
        offersPermission = false
        policy.notNow()
    }

    func received(token data: Data) {
        token = PushToken.hex(data)
    }

    /// Sends the token to `instance` when it is needed (see the type's comment). Failures wait for the next try.
    func sync(client: APIClient?, instance: URL?, keyTag: String?) async {
        guard isOn, let token, let client, let instance, let keyTag,
              memory.needsSend(instance: instance, token: token, keyTag: keyTag)
        else {
            return
        }
        do {
            try await client.registerPushToken(token, environment: .current, instance: instance)
            memory.remember(instance: instance, token: token, keyTag: keyTag)
            memory.setPendingDelete(false, instance: instance)
        } catch {
            // Offline or refused: tried again at the next launch or key change.
        }
    }

    /// Sign-out: removes the token from `instance` before its key is revoked, waiting at most `signOutWait`.
    /// Best-effort.
    func unregister(client: APIClient, instance: URL) async {
        memory.forget(instance: instance)
        memory.setPendingDelete(false, instance: instance)
        let request = Task { try? await client.unregisterPushToken() }
        let timer = Task { [signOutWait] in
            try? await Task.sleep(for: signOutWait)
            request.cancel()
        }
        await request.value
        timer.cancel()
    }

    /// A tapped notification, kept as sent: at a cold launch it can arrive before the instances are known.
    func open(path: String?, instance: String?) {
        tapped = TappedNotification(path: path, instance: instance)
    }
}
