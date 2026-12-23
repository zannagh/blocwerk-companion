import Foundation
import Testing
@testable import Blocwerk

/// Sets that one person logged and could not save stay theirs when somebody else signs in on the same iPhone.
@MainActor
struct TrainingOwnerTests {
    private static let alexId = UUID()
    private let alex = MarkReader(accountId: alexId, keyTag: "alex")
    private let alexLater = MarkReader(accountId: alexId, keyTag: "alex2")
    private let sam = MarkReader(accountId: UUID(), keyTag: "sam")
    private let nobody = MarkReader()
    private let store = TrainingDraftStore(
        defaults: UserDefaults(suiteName: "training-owner-\(UUID().uuidString)") ?? .standard)

    private func seat(_ reader: MarkReader, _ instance: String = "fixtures") -> TrainingSeat {
        TrainingSeat(instance: instance, reader: reader)
    }

    private func pullups(_ reps: Int) -> PullupDraft {
        PullupDraft(weight: 0, sets: [reps], clientRequestId: UUID())
    }

    private func logged(_ reader: MarkReader, reps: Int) -> PullupLog {
        let log = PullupLog(store: store)
        log.open(for: seat(reader))
        (0..<reps).forEach { _ in log.addRep() }
        log.finishSet()
        return log
    }

    @Test func eachPersonFindsOnlyTheirOwn() {
        let alexs = pullups(7)
        let sams = pullups(3)
        store.save(alexs, instance: "x", reader: alex)
        store.save(sams, instance: "x", reader: sam)
        #expect(store.load(PullupDraft.self, instance: "x", reader: alexLater) == alexs, "Sam's took its place")
        #expect(store.load(PullupDraft.self, instance: "x", reader: sam) == sams)
        #expect(!store.hasDraft(kind: .hangboard, instance: "x", reader: sam))
        #expect(!store.hasDraft(kind: .pullups, instance: "y", reader: sam))
        #expect(store.unsentCount(instance: "x", reader: sam) == 1)

        store.signOut(sam, instance: "x")
        #expect(store.all(instance: "x").map(\.id) == [alexs.clientRequestId])
        store.signOut(nobody, instance: "x")
        #expect(store.all(instance: "x").count == 1)
    }

    /// The screen stays open while Alex is signed out and Sam signs in.
    @Test func setsOnTheScreenAreNotSavedForTheNextPerson() async {
        let log = logged(alex, reps: 7)
        log.open(for: seat(nobody))
        #expect(log.sets == [7], "signed out: the sets wait for the next sign-in")
        log.open(for: seat(sam))
        #expect(log.sets.isEmpty && log.notice == nil)
        #expect(store.load(PullupDraft.self, instance: "fixtures", reader: alex)?.sets == [7])
        log.open(for: seat(alexLater))
        #expect(log.sets == [7] && log.notice == "Restored your unsent session.")
    }

    /// Save tapped before the screen heard of the change.
    @Test func savingAsSomebodyElseSendsNothing() async {
        let service = FixtureActivityService()
        let hangboard = HangboardLog(store: store)
        hangboard.open(for: seat(alex, service.cacheIdentity))
        hangboard.start()
        hangboard.stop()
        await hangboard.finish(using: service, reader: sam)
        #expect(!hangboard.isFinished && hangboard.sets.isEmpty)
        #expect(store.hasDraft(kind: .hangboard, instance: service.cacheIdentity, reader: alex))
    }

    @Test func theSamePersonWithANewKeyKeepsTheSets() {
        let log = logged(alex, reps: 5)
        let id = log.clientRequestId
        log.open(for: seat(alexLater))
        #expect(log.sets == [5] && log.clientRequestId == id)
        #expect(store.all(instance: "fixtures").map(\.id) == [id])
    }

    /// Logged without a signal: once the instance names the account, the next key finds the session.
    @Test func theAccountIsWrittenOnceItIsKnown() {
        let unnamed = MarkReader(accountId: nil, keyTag: "alex")
        store.save(pullups(4), instance: "x", reader: unnamed)
        #expect(!store.hasDraft(kind: .pullups, instance: "x", reader: alexLater))
        store.signIn(alex, instance: "x")
        #expect(store.hasDraft(kind: .pullups, instance: "x", reader: alexLater))
        #expect(store.unclear(instance: "x", reader: sam).isEmpty)
    }

    /// After an account merge the same key answers with the other account.
    @Test func afterAnAccountMergeTheSessionIsStillTheirs() {
        store.save(pullups(4), instance: "x", reader: alex)
        let merged = MarkReader(accountId: UUID(), keyTag: alex.keyTag)
        store.signIn(merged, instance: "x")
        #expect(store.hasDraft(kind: .pullups, instance: "x", reader: merged))
        #expect(store.hasDraft(kind: .pullups, instance: "x", reader: MarkReader(accountId: merged.accountId, keyTag: "new")))
    }

    /// Older versions kept one session per kind under its own key, with no owner.
    @Test func anOldSessionAsksFirst() throws {
        let old = HangboardDraft(edgeSize: 18, weight: 5, sets: [10, 12], clientRequestId: UUID())
        store.defaults.set(try JSONEncoder().encode(old), forKey: "trainingDraft.x.hangboard")
        #expect(store.load(HangboardDraft.self, instance: "x", reader: sam) == nil)
        #expect(store.unclear(instance: "x", reader: nobody).isEmpty, "nobody is signed in to ask")
        let asked = store.unclear(instance: "x", reader: sam)
        #expect(UnclearWrites.summary(asked.map(UnclearItem.init)) == "1 change on this iPhone was not sent: 1 hangboard session.")
        // Another session and a sign-out do not lose it.
        store.save(pullups(3), instance: "x", reader: sam)
        store.signOut(sam, instance: "x")
        #expect(store.unclear(instance: "x", reader: sam).map(\.id) == [old.clientRequestId])

        store.claimUnclear(instance: "x", reader: sam)
        #expect(store.load(HangboardDraft.self, instance: "x", reader: sam) == old)
        #expect(store.unclear(instance: "x", reader: alex).isEmpty && store.all(instance: "x").count == 1)
    }

    @Test func anOldSessionCanBeDeleted() throws {
        store.defaults.set(try JSONEncoder().encode(pullups(6)), forKey: "trainingDraft.x.pullups")
        store.deleteUnclear(instance: "x", reader: sam)
        #expect(store.all(instance: "x").isEmpty)
    }

    /// The question before a sign-out counts sessions of an instance that is not open too.
    @Test func aSignOutTakesOnlyItsOwnSessions() async throws {
        let base = try #require(URL(string: "https://\(UUID().uuidString.lowercased()).test"))
        let partition = WallCaches.partition(for: base)
        let app = TrainingDraftStore()
        defer { app.defaults.removeObject(forKey: "trainingDrafts.\(partition)") }
        app.save(pullups(2), instance: partition, reader: MarkReader(keyTag: MarkReader.tag(of: "bwk_sam")))
        app.save(pullups(9), instance: partition, reader: alex)
        let credentials = InMemoryCredentialStore()
        try credentials.save("bwk_sam", for: base)
        let (session, _) = StubURLProtocol.session { _ in (200, Data()) }
        let auth = AuthStore(credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "c"), session: session)
        let leaving = try await auth.leavingReader(on: base)
        #expect(app.unsentCount(instance: partition, reader: leaving.marks) == 1)
        WallCaches.clear(for: base, signingOut: leaving)
        #expect(app.all(instance: partition).map(\.ownerId) == [Self.alexId])
    }
}
