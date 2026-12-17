import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct TermsAgreementTests {
    private nonisolated static let pending = #"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","displayName":"Alex","email":null,"avatarUrl":null,"keyName":"iPhone","termsAcceptedAt":null}"#
    private nonisolated static let agreed = #"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","displayName":"Alex","email":null,"avatarUrl":null,"keyName":"iPhone","termsAcceptedAt":"2026-12-17T10:00:00+00:00"}"#
    private nonisolated static let older = #"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","displayName":"Alex","email":null,"avatarUrl":null,"keyName":"iPhone"}"#

    private nonisolated static let accountId = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10")!

    private func signedIn(accountJSON: String, terms: @escaping @Sendable (URLRequest) -> Int = { _ in 204 }) async throws -> (AuthStore, URL) {
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path() == "/api/v1/me/terms" ? (terms(request), Data()) : (200, Data(accountJSON.utf8))
        }
        let credentials = InMemoryCredentialStore()
        try credentials.save("bwk_key", for: base)
        let auth = AuthStore(credentials: credentials, session: session)
        await auth.load(instance: base)
        return (auth, base)
    }

    @Test func theAccountSaysWhetherItAgreed() throws {
        func status(_ json: String) throws -> TermsStatus {
            try JSONDecoder().decode(Account.self, from: Data(json.utf8)).terms
        }
        #expect(try status(Self.pending) == .pending)
        #expect(try status(Self.agreed) == .agreed("2026-12-17T10:00:00+00:00"))
        #expect(try status(Self.older) == .unknown)
    }

    @Test func anAccountThatHasNotAgreedHoldsBackWritesAndAsks() async throws {
        let (auth, _) = try await signedIn(accountJSON: Self.pending)
        auth.syncTermsPrompt()

        #expect(auth.mustAgreeToTerms)
        #expect(auth.showsTerms)
    }

    @Test func anAgreedAccountOrAnOlderInstanceAsksNothing() async throws {
        for json in [Self.agreed, Self.older] {
            let (auth, _) = try await signedIn(accountJSON: json)
            auth.syncTermsPrompt()
            #expect(!auth.mustAgreeToTerms)
            #expect(!auth.showsTerms)
        }
        #expect(!TermsGate.holdsBackWrites(.signedOut))
        #expect(!TermsGate.holdsBackWrites(.signedIn(nil)))
    }

    @Test func aRefusalForTheRulesHoldsWritesBackAndShowsTheSheetForAnAccountTheAppThoughtFree() async throws {
        let (auth, _) = try await signedIn(accountJSON: Self.agreed)
        auth.syncTermsPrompt()
        #expect(!auth.mustAgreeToTerms)

        await auth.requireTerms(owner: Self.accountId, partition: nil)

        #expect(auth.mustAgreeToTerms)
        #expect(auth.showsTerms)
    }

    @Test func aRefusalOfAnotherAccountOrInstanceOrAnUnownedWriteChangesNothing() async throws {
        let (auth, base) = try await signedIn(accountJSON: Self.agreed)
        auth.syncTermsPrompt()

        await auth.requireTerms(owner: UUID(), partition: nil)
        await auth.requireTerms(owner: nil, partition: nil)
        await auth.requireTerms(owner: Self.accountId, partition: "another-instance")
        #expect(!auth.mustAgreeToTerms)
        #expect(!auth.showsTerms)

        await auth.requireTerms(owner: Self.accountId, partition: WallCaches.partition(for: base))
        #expect(auth.mustAgreeToTerms)
        #expect(auth.showsTerms)
    }

    @Test func anUploadRefusalNeedsNoOwner() async throws {
        let (auth, _) = try await signedIn(accountJSON: Self.agreed)
        await auth.requireTerms(owner: nil, partition: nil, anyOwner: true)
        #expect(auth.mustAgreeToTerms)
    }

    @Test func aRefusalForAnAccountNotReadYetChangesNothing() async {
        let auth = AuthStore(credentials: InMemoryCredentialStore(), session: StubURLProtocol.session { _ in (200, Data()) }.0)
        await auth.requireTerms(owner: nil, partition: nil, anyOwner: true)
        #expect(!auth.showsTerms)
    }

    @Test func agreeingAnnouncesItSoQueuesSend() async throws {
        let (auth, _) = try await signedIn(accountJSON: Self.pending)
        auth.syncTermsPrompt()
        var heard = 0
        let token = NotificationCenter.default.addObserver(forName: .termsAgreed, object: nil, queue: nil) { _ in heard += 1 }
        defer { NotificationCenter.default.removeObserver(token) }

        await auth.agreeToTerms()

        #expect(heard == 1)
    }

    @Test func agreeingPostsOnceAndOpensTheWrites() async throws {
        let (auth, base) = try await signedIn(accountJSON: Self.pending)
        auth.syncTermsPrompt()

        await auth.agreeToTerms()

        let posts = StubURLProtocol.recorded(for: base).filter { $0.url?.path() == "/api/v1/me/terms" }
        #expect(posts.count == 1)
        #expect(posts.first?.httpMethod == "POST")
        #expect(posts.first?.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_key")
        #expect(!auth.mustAgreeToTerms)
        #expect(!auth.showsTerms)
        #expect(auth.termsFailure == nil)
    }

    @Test func aFailureShowsAnErrorAndTheSheetCanComeBack() async throws {
        let (auth, _) = try await signedIn(accountJSON: Self.pending) { _ in 500 }
        auth.syncTermsPrompt()

        await auth.agreeToTerms()

        #expect(auth.mustAgreeToTerms)
        #expect(auth.termsFailure != nil)
        auth.showsTerms = false
        await auth.reopenTerms()
        #expect(auth.showsTerms)

        await auth.agreeToTerms()
        #expect(auth.termsFailure != nil)
    }

    @Test func theSheetWaitsForALinkOrTheAppleOffer() {
        #expect(TermsGate.mayPresent(linkIsOpen: false, appleOfferIsOpen: false))
        #expect(!TermsGate.mayPresent(linkIsOpen: true, appleOfferIsOpen: false))
        #expect(!TermsGate.mayPresent(linkIsOpen: false, appleOfferIsOpen: true))
    }

    @Test func theAppleOfferStaysOpenFromTheQuestionThroughTheLinkingToTheOutcome() {
        #expect(AppleLinkOffer.isOpen(asking: true, linking: false, outcome: nil))
        // Link Apple ID was tapped: the question is closed, Apple's sign-in is up.
        #expect(AppleLinkOffer.isOpen(asking: false, linking: true, outcome: nil))
        #expect(AppleLinkOffer.isOpen(asking: false, linking: false, outcome: "Your Apple ID is linked."))
        #expect(!AppleLinkOffer.isOpen(asking: false, linking: false, outcome: nil))
    }

    @Test func agreementBelongsToTheAccount() async throws {
        let gate = DispatchSemaphore(value: 0)
        let (auth, base) = try await signedIn(accountJSON: Self.pending) { _ in
            gate.wait()
            return 204
        }
        let other = Account(id: UUID(), displayName: "Sam", email: nil, avatarUrl: nil, keyName: "iPhone", terms: .pending)

        let agreeing = Task { await auth.agreeToTerms() }
        while StubURLProtocol.recorded(for: base).filter({ $0.url?.path() == "/api/v1/me/terms" }).isEmpty {
            await Task.yield()
        }
        auth.state = .signedIn(other)
        gate.signal()
        await agreeing.value

        #expect(auth.mustAgreeToTerms)
        #expect(TermsGate.accountToAsk(auth.state) == other.id)
    }

    @Test func aLateFailureOfTheOldAccountSaysNothingToTheNewOne() async throws {
        let gate = DispatchSemaphore(value: 0)
        let (auth, base) = try await signedIn(accountJSON: Self.pending) { _ in
            gate.wait()
            return 500
        }
        let other = Account(id: UUID(), displayName: "Sam", email: nil, avatarUrl: nil, keyName: "iPhone", terms: .pending)

        let agreeing = Task { await auth.agreeToTerms() }
        while StubURLProtocol.recorded(for: base).filter({ $0.url?.path() == "/api/v1/me/terms" }).isEmpty {
            await Task.yield()
        }
        auth.state = .signedIn(other)
        gate.signal()
        await agreeing.value

        #expect(auth.termsFailure == nil)
        #expect(auth.mustAgreeToTerms)
    }

    @Test func switchingToAnAccountThatNeedsToAgreeAsksAgain() async throws {
        let (auth, _) = try await signedIn(accountJSON: Self.agreed)
        auth.syncTermsPrompt()
        #expect(!auth.showsTerms)

        auth.state = .signedIn(Account(id: UUID(), displayName: "Sam", email: nil, avatarUrl: nil, keyName: "iPhone", terms: .pending))
        auth.syncTermsPrompt()

        #expect(auth.showsTerms)
        auth.state = .signedOut
        auth.syncTermsPrompt()
        #expect(!auth.showsTerms)
    }
}
