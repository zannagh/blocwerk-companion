import Foundation
@testable import Blocwerk

/// Canned answers and a store wired to a stubbed instance, shared by the Sign in with Apple and linking tests.
enum AppleSignInFixtures {
    nonisolated static let issued = #"{"token":"bwk_apple","keyId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a11","name":"iPhone: Test"}"#
    nonisolated static let profileJSON = #"{"id":"00000000-0000-0000-0000-00000000b10c","name":"A","accountName":"A","customDisplayName":null,"role":"User","memberSince":"2025-01-01T00:00:00+00:00","avatarUrl":null,"homeWallId":null,"gradeScale":"font","notifications":{},"appleLinked":false}"#
    nonisolated static let account = #"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","displayName":"Alex","email":null,"avatarUrl":null,"keyName":"iPhone: Test"}"#

    @MainActor static func makeStore(
        apple: FakeAppleAuthorizer = FakeAppleAuthorizer(), credentials: InMemoryCredentialStore = InMemoryCredentialStore(),
        handler: @escaping StubURLProtocol.Handler
    ) -> (AuthStore, InMemoryCredentialStore, FakeAppleAuthorizer, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let auth = AuthStore(
            credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "x"), appleAuthorizer: apple, session: session)
        return (auth, credentials, apple, base)
    }

    nonisolated static func happy(_ request: URLRequest) -> (Int, Data) {
        switch request.url?.path() {
        case "/api/device-link/apple/nonce": (200, Data(#"{"nonce":"server-nonce-1"}"#.utf8))
        case "/api/device-link/apple": (200, Data(issued.utf8))
        default: (200, Data(account.utf8))
        }
    }
}
