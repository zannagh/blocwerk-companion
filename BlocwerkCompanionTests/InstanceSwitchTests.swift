import Foundation
import Testing
@testable import Blocwerk

/// Answers that arrive after the active instance changed must not land on the new one.
@MainActor
struct InstanceSwitchTests {
    /// A browser sheet during which the user switches to another instance.
    private final class SwitchingAuthenticator: WebAuthenticator {
        let whileOpen: () async -> Void

        init(whileOpen: @escaping () async -> Void) {
            self.whileOpen = whileOpen
        }

        func authenticate(_ url: URL, callbackScheme: String) async throws(DeviceLinkError) -> URL {
            await whileOpen()
            let state = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first { $0.name == "state" }?.value ?? ""
            return URL(string: "blocwerk-companion://auth?code=c&state=\(state)")!
        }
    }

    private nonisolated static func account(_ name: String) -> Data {
        Data(#"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","displayName":"\#(name)","email":null,"avatarUrl":null,"keyName":"k"}"#.utf8)
    }

    @Test func anAccountForTheInstanceLeftBehindIsDropped() async throws {
        let (session, base) = StubURLProtocol.session { request in
            if request.url?.path().hasPrefix("/a/") == true {
                Thread.sleep(forTimeInterval: 0.4)
                return (200, Self.account("Ay"))
            }
            return (200, Self.account("Bea"))
        }
        let credentials = InMemoryCredentialStore()
        let a = base.appending(path: "a")
        let b = base.appending(path: "b")
        try credentials.save("bwk_a", for: a)
        try credentials.save("bwk_b", for: b)
        let auth = AuthStore(credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "x"), session: session)

        let first = Task { await auth.load(instance: a) }
        try await Task.sleep(for: .milliseconds(100))
        await auth.load(instance: b)
        await first.value

        guard case .signedIn(let account) = auth.state else {
            Issue.record("not signed in: \(auth.state)")
            return
        }
        #expect(account?.displayName == "Bea")
        #expect(auth.instance == b)
    }

    @Test func aSignInFinishedOnAnotherInstanceIsAbandoned() async throws {
        let (session, base) = StubURLProtocol.session { _ in
            (200, Data(#"{"token":"bwk_new","keyId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a11","name":"n"}"#.utf8))
        }
        let a = base.appending(path: "a")
        let b = base.appending(path: "b")
        let credentials = InMemoryCredentialStore()
        var auth: AuthStore?
        let switcher = SwitchingAuthenticator { await auth?.load(instance: b) }
        auth = AuthStore(credentials: credentials, authenticator: switcher, session: session)
        let store = try #require(auth)

        await store.load(instance: a)
        store.prepareSignIn()
        await store.signIn()

        #expect(credentials.count == 0)
        #expect(store.instance == b)
        #expect(store.state == .signedOut)
        #expect(store.notice == nil)
    }
}
