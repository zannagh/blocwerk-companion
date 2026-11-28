import Foundation
import Observation

/// Whether this iPhone is linked to the configured instance, and the API client that goes with
/// it. The key itself lives only in the credential store and in this object's memory.
@MainActor
@Observable
final class AuthStore {
    var state = AuthState.signedOut
    /// Shown on the sign-in screen after a failed or ended sign-in.
    var notice: String?
    private(set) var instance: URL?
    /// The link being made while `state` is `.confirming` or `.signingIn`; its match code is on screen.
    var pendingLink: DeviceLink?

    @ObservationIgnored let credentials: any CredentialStore
    @ObservationIgnored let authenticator: any WebAuthenticator
    @ObservationIgnored let session: URLSession
    @ObservationIgnored var key: String?
    /// Debug screenshots: a fixed state, no Keychain, no network.
    @ObservationIgnored private var isStub = false

    init(
        credentials: any CredentialStore = KeychainCredentialStore(),
        authenticator: any WebAuthenticator = SystemWebAuthenticator(),
        session: URLSession = .shared
    ) {
        self.credentials = credentials
        self.authenticator = authenticator
        self.session = session
    }

    /// A client for the instance, signing with the stored key when there is one.
    var client: APIClient? {
        guard let instance else {
            return nil
        }
        var client = APIClient(baseURL: instance, session: session)
        if let key {
            client.authorizer = BearerAuthorizer(key: key)
            client.onUnauthorized = { [weak self] in
                await self?.keyStoppedWorking(key)
            }
        }
        return client
    }

    /// Picks up the key stored for `instance` (called on launch and when the address changes).
    func load(instance: URL?) async {
        guard !isStub else {
            return
        }
        self.instance = instance
        notice = nil
        pendingLink = nil
        key = instance.flatMap { try? credentials.key(for: $0) }
        state = key == nil ? .signedOut : .signedIn(nil)
        await refreshAccount()
    }

    /// Asks the instance who the key belongs to. Offline, the stored key keeps the user signed in.
    /// An answer that arrives after a switch to another instance or key is dropped.
    func refreshAccount() async {
        guard let asked = key, let client, let askedInstance = instance else {
            return
        }
        guard let account = try? await client.account(), instance == askedInstance, key == asked else {
            return
        }
        state = .signedIn(account)
    }

    /// A 401 for the key in use: it was revoked or expired, so it is forgotten here too. A 401 for
    /// a key that was already replaced changes nothing.
    func keyStoppedWorking(_ failedKey: String) {
        guard key == failedKey, let instance else {
            return
        }
        try? credentials.delete(for: instance)
        WallCaches.clear(for: instance, discardingQueue: false)
        key = nil
        state = .signedOut
        notice = "This iPhone was signed out. Sign in again to continue."
    }

    func useStub(_ state: AuthState, instance: URL?) {
        isStub = true
        self.instance = instance
        self.state = state
        #if DEBUG
        if state == .confirming || state == .signingIn, let instance {
            pendingLink = .sample(instance: instance)
        }
        #endif
    }
}
