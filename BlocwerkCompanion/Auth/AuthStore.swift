import Foundation
import Observation

/// Whether this iPhone is linked to the configured instance, and the API client that goes with
/// it. The key itself lives only in the credential store and in this object's memory.
@MainActor
@Observable
final class AuthStore {
    var state = AuthState.signedOut {
        didSet {
            if state.isSignedIn, !oldValue.isSignedIn, let instance {
                onSignedIn(instance)
            }
        }
    }
    /// Shown on the sign-in screen after a failed or ended sign-in.
    var notice: String?
    private(set) var instance: URL?
    /// The instance whose stored key was read: until it is `instance`, `state` does not yet say whether this iPhone is
    /// signed in there.
    private(set) var keyReadFor: URL?
    /// The link being made while `state` is `.confirming` or `.signingIn`; its match code is on screen.
    var pendingLink: DeviceLink?
    /// A key was just made by the web sign-in: the moment the instance lets an Apple ID be linked, so the app offers it
    /// once. Sign in with Apple itself never sets this (it needs a linked Apple ID).
    var offersAppleLink = false
    /// The offer to link an Apple ID is being checked or shown; the rules sheet waits for it.
    var appleOfferIsOpen = false
    /// The community-rules sheet is up (or asked for by a held-back control); see `AuthStore+Terms`.
    var showsTerms = false
    /// Why the last attempt to agree failed; nil otherwise.
    var termsFailure: String?
    /// The agreement is on its way to the instance.
    var isAgreeing = false

    @ObservationIgnored let credentials: any CredentialStore
    @ObservationIgnored let authenticator: any WebAuthenticator
    @ObservationIgnored let appleAuthorizer: any AppleAuthorizing
    /// Face ID is on: a missing or rejected key is replaced by Sign in with Apple without asking.
    @ObservationIgnored var automaticAppleSignIn = false
    @ObservationIgnored var automaticAttempts: Set<URL> = []
    @ObservationIgnored let session: URLSession
    /// Forgotten whenever a key is, so the next person to sign in starts with Apple Health off.
    @ObservationIgnored var healthMemory = HealthMemory()
    @ObservationIgnored var healthSync = HealthSync.shared
    /// The scan-first walls waiting on this device: an account's go with its sign-out.
    @ObservationIgnored var scanFirstMemory = ScanFirstMemory.app
    /// The boulder lists' filters: an account's go with its sign-out too.
    @ObservationIgnored var filterMemory = BoulderFilterMemory()
    /// Where `HealthBackgroundAccount` keeps the account a background Health check uses.
    @ObservationIgnored var backgroundAccounts = UserDefaults.standard
    /// Instances that did not take a Health switch-off just now.
    @ObservationIgnored var healthSendFailed: Set<URL> = []
    @ObservationIgnored var key: String?
    /// Called with the instance's client before its key is revoked on sign-out: the app removes its push token there.
    @ObservationIgnored var beforeSignOut: @MainActor (APIClient, URL) async -> Void = { _, _ in }
    /// Called after an explicit sign-out with who signed out: the app stops and deletes their uploads.
    @ObservationIgnored var onSignedOut: @MainActor (LeavingReader, URL) -> Void = { _, _ in }
    /// Called whenever this iPhone becomes signed in on an instance (also by a key read at launch).
    @ObservationIgnored var onSignedIn: @MainActor (URL) -> Void = { _ in }
    /// Debug screenshots: a fixed state, no Keychain, no network.
    @ObservationIgnored private var isStub = false

    init(
        credentials: any CredentialStore = KeychainCredentialStore(),
        authenticator: any WebAuthenticator = SystemWebAuthenticator(),
        appleAuthorizer: any AppleAuthorizing = SystemAppleAuthorizer(),
        session: URLSession = .shared
    ) {
        self.credentials = credentials
        self.authenticator = authenticator
        self.appleAuthorizer = appleAuthorizer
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
        guard await loadKey(instance: instance) else {
            return
        }
        await refreshAccount()
        await signInWithAppleIfNeeded()
    }

    /// Only the stored key: no network and no Sign in with Apple, for work the system woke the app for without a
    /// screen. false when another address became active meanwhile, or for a stub.
    @discardableResult
    func loadKey(instance: URL?) async -> Bool {
        guard !isStub else {
            return false
        }
        self.instance = instance
        notice = nil
        pendingLink = nil
        let loaded = if let instance { await credentials.loadKey(for: instance) } else { String?.none }
        // Another address became active while the key was read: its load is the one that counts.
        guard self.instance == instance else {
            return false
        }
        key = loaded
        state = key == nil ? .signedOut : .signedIn(nil)
        keyReadFor = instance
        return true
    }

    /// The key stored for `instance`, read from the store at the time it is asked for (with its Face ID check where it
    /// has one), never the key in memory: while another instance is being switched to, that one may still belong to the
    /// instance before. A read that fails throws; it is not taken as "no key".
    func storedKey(for instance: URL) async throws -> String? {
        try await credentials.readKey(for: instance)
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
        if let known = HealthBackgroundAccount.account(on: askedInstance, defaults: backgroundAccounts), known != account.id {
            forgetBackgroundAccount(on: askedInstance)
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
        forgetBackgroundAccount(on: instance)
        WallCaches.clear(for: instance)
        healthMemory.forget(instance: instance, keepsSaving: true)
        scanFirstMemory.forget(instance: instance, account: readerId)
        filterMemory.forget(readerId)
        key = nil
        state = .signedOut
        notice = "This device was signed out. Sign in again to continue."
        Task { await signInWithAppleIfNeeded() }
    }

    func useStub(_ state: AuthState, instance: URL?) {
        isStub = true
        self.instance = instance
        self.state = state
        keyReadFor = instance
        #if DEBUG
        if state == .confirming || state == .signingIn, let instance {
            pendingLink = .sample(instance: instance)
        }
        #endif
    }

    /// Debug stub (UI tests): Continue signs in at once, with no browser, key or network. False for a real store.
    func finishesStubSignIn() -> Bool {
        #if DEBUG
        guard isStub else {
            return false
        }
        pendingLink = nil
        state = .signedIn(nil)
        return true
        #else
        false
        #endif
    }
}
