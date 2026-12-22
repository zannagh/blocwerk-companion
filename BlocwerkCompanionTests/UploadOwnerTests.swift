import Foundation
import Testing
@testable import Blocwerk

/// A clip or photo that one person could not send stays theirs when somebody else signs in on the same iPhone.
@MainActor
struct UploadOwnerTests {
    private nonisolated static let alex = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a50")!
    private nonisolated static let sam = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a60")!

    private let auth: AuthStore
    private let credentials = InMemoryCredentialStore()
    private let base: URL
    private let transport = FakeUploadTransport()
    private let store = MemoryUploadStore()
    private var partition: String { WallCaches.partition(for: base) }

    init() {
        let (session, base) = StubURLProtocol.session { request in
            let isAlex = request.value(forHTTPHeaderField: "Authorization")?.contains("alex") == true
            let id = (isAlex ? Self.alex : Self.sam).uuidString
            return (200, Data(#"{"id":"\#(id)","displayName":"A","email":"a@x.test","avatarUrl":null,"keyName":"iPhone"}"#.utf8))
        }
        self.base = base
        auth = AuthStore(credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "c"), session: session)
    }

    private var keys: [String?] {
        transport.requests.map { $0.request.value(forHTTPHeaderField: "Authorization") }
    }

    /// The app started again with what is on disk.
    private func center() -> UploadCenter {
        let center = UploadTestKit.center(transport, store: store)
        auth.onSignedOut = { leaving, instance in center.signOut(leaving.marks, of: WallCaches.partition(for: instance)) }
        return center
    }

    private func signIn(_ key: String, _ center: UploadCenter? = nil) async throws {
        try credentials.save(key, for: base)
        await auth.load(instance: base)
        center?.signIn(auth.markReader, instance: partition)
    }

    private func clip() throws -> UploadJob {
        try UploadTestKit.job(video: true, instance: partition)
    }

    private func enqueue(_ job: UploadJob, in center: UploadCenter) async throws {
        await center.enqueue(job, client: try #require(auth.client), reader: auth.markReader)
    }

    private func listed(_ center: UploadCenter) -> [UUID] {
        center.jobs(wallId: UploadTestKit.wall, reader: auth.markReader).map(\.id)
    }

    private func exists(_ job: UploadJob) -> Bool {
        FileManager.default.fileExists(atPath: job.bodyFile.path(percentEncoded: false))
    }

    /// `status` nil: the connection broke. 401: Alex's key no longer worked.
    @Test(arguments: [nil, 401, 500])
    func alexsFailedClipWaitsForAlex(status: Int?) async throws {
        try await signIn("bwk_alex")
        let first = center()
        let clip = try clip()
        defer { UploadFiles.remove(clip.bodyFile) }
        try await enqueue(clip, in: first)
        first.handle(.finished(.answer(clip.id, status: status)))
        auth.keyStoppedWorking("bwk_alex")

        let later = center()
        try await signIn("bwk_sam", later)
        await later.retry(clip.id, client: try #require(auth.client), reader: auth.markReader)
        #expect(keys == ["Bearer bwk_alex"], "sent with \(keys)")
        #expect(listed(later).isEmpty && later.unclear(on: partition, reader: auth.markReader).isEmpty)
        #expect(SyncSources.read(
            instance: base, isSignedIn: true, isOnline: true, queue: nil, reader: auth.markReader, jobs: later.jobs).pending == 0)
        // Sam signs out: only Sam's go.
        #expect(later.unsentCount(on: partition, reader: auth.markReader) == 0)
        await auth.signOut()
        #expect(exists(clip) && store.load().map(\.id) == [clip.id])

        try await signIn("bwk_alex2", later)
        #expect(listed(later) == [clip.id])
        await later.retry(clip.id, client: try #require(auth.client), reader: auth.markReader)
        #expect(keys == ["Bearer bwk_alex", "Bearer bwk_alex2"])
    }

    @Test func aSignOutStopsAndDeletesTheOwnUploadsAndCountsThem() async throws {
        try await signIn("bwk_sam")
        let center = center()
        let running = try clip()
        let stopped = try clip()
        try await enqueue(running, in: center)
        try await enqueue(stopped, in: center)
        center.handle(.finished(.answer(stopped.id, status: 500)))
        let reader = try await auth.leavingReader(on: base).marks
        #expect(center.unsentCount(on: partition, reader: reader) == 2)
        await auth.signOut()
        #expect(center.jobs.isEmpty && store.load().isEmpty && !exists(running) && !exists(stopped))
        #expect(transport.cancelled == [running.id])
    }

    /// The clip was still being made ready when its owner signed out.
    @Test func aClipReadyAfterTheSignOutIsNotSentAnyMore() async throws {
        try await signIn("bwk_sam")
        let center = center()
        let client = try #require(auth.client)
        let reader = auth.markReader
        await auth.signOut()
        let late = try clip()
        await center.enqueue(late, client: client, reader: reader)
        #expect(center.jobs.isEmpty && keys.isEmpty && !exists(late))
    }

    @Test func anInstanceThatIsNotOpenAsksForItsKeyAndLosesOnlyItsOwn() async throws {
        try await signIn("bwk_sam")
        let center = center()
        let sams = try clip()
        let alexs = try clip()
        defer { UploadFiles.remove(alexs.bodyFile) }
        try await enqueue(sams, in: center)
        await center.enqueue(
            alexs, client: try #require(auth.client), reader: MarkReader(accountId: Self.alex, keyTag: MarkReader.tag(of: "bwk_alex")))
        await auth.load(instance: URL(string: "https://other.test"))
        #expect(center.hasUnsent(on: partition))
        let reader = try await auth.leavingReader(on: base, uploadsWait: true).marks
        #expect(center.unsentCount(on: partition, reader: reader) == 1)
        await auth.signOut(of: base)
        #expect(center.jobs.map(\.id) == [alexs.id])
    }

    /// `uploads.json` of an older version has no owner in it.
    @Test func anOldClipAsksFirst() async throws {
        var old = try clip()
        defer { UploadFiles.remove(old.bodyFile) }
        old.state = .failed(message: "The upload was interrupted. Try again.", permanent: false)
        let text = String(decoding: try JSONEncoder().encode([old]), as: UTF8.self)
        #expect(!text.contains("owner"))
        store.save(try JSONDecoder().decode([UploadJob].self, from: Data(text.utf8)))

        let center = center()
        #expect(center.unclear(on: partition, reader: auth.markReader).isEmpty, "nobody is signed in to ask")
        try await signIn("bwk_sam", center)
        let client = try #require(auth.client)
        await center.retry(old.id, client: client, reader: auth.markReader)
        #expect(keys.isEmpty && listed(center).isEmpty)
        let asked = center.unclear(on: partition, reader: auth.markReader)
        #expect(UnclearWrites.summary(asked.map(UnclearItem.init)).hasPrefix("1 change on this iPhone was not sent: 1 video ("))

        await center.claimUnclear(on: partition, reader: auth.markReader, client: client)
        #expect(keys == ["Bearer bwk_sam"] && listed(center) == [old.id])
        #expect(store.load().first?.ownerId == Self.sam)
    }

    @Test func anOldClipCanBeDeletedAndTheOthersStay() async throws {
        var old = try clip()
        old.state = .failed(message: "x", permanent: false)
        store.save([old])
        let center = center()
        try await signIn("bwk_sam", center)
        let own = try clip()
        defer { UploadFiles.remove(own.bodyFile) }
        try await enqueue(own, in: center)
        center.deleteUnclear(on: partition, reader: auth.markReader)
        #expect(center.jobs.map(\.id) == [own.id] && !exists(old) && exists(own))
    }

    /// After an account merge the same key answers with the other account.
    @Test func afterAnAccountMergeTheClipIsStillTheirs() async throws {
        try await signIn("bwk_alex")
        let first = center()
        let clip = try clip()
        defer { UploadFiles.remove(clip.bodyFile) }
        try await enqueue(clip, in: first)
        first.handle(.finished(.answer(clip.id, status: 500)))

        let merged = MarkReader(accountId: Self.sam, keyTag: MarkReader.tag(of: "bwk_alex"))
        let later = center()
        later.signIn(merged, instance: partition)
        #expect(later.jobs(wallId: UploadTestKit.wall, reader: merged).map(\.id) == [clip.id])
        #expect(later.unsentCount(on: partition, reader: merged) == 1)
        #expect(store.load().first?.ownerId == Self.sam)
        // The next sign-in with another key finds it by the new account.
        #expect(later.jobs(wallId: UploadTestKit.wall, reader: MarkReader(accountId: Self.sam, keyTag: "new")).count == 1)
    }

    /// Two instances can know the same account, when one is a copy of the other.
    @Test func aSignInLeavesTheUploadsOfAnotherInstanceAlone() async throws {
        try await signIn("bwk_alex")
        let center = center()
        let clip = try clip()
        defer { UploadFiles.remove(clip.bodyFile) }
        try await enqueue(clip, in: center)
        let here = auth.markReader
        center.signIn(MarkReader(accountId: Self.alex, keyTag: "copy"), instance: "copy.test")
        #expect(store.load().first?.ownerTag == here.keyTag)
        // Signed out here without a signal: the key alone still finds it.
        #expect(center.unsentCount(on: partition, reader: MarkReader(keyTag: here.keyTag)) == 1)
    }

    /// Signed out while the request was being made: the file is gone, so nothing may start.
    @Test func aSignOutWhileTheRequestIsMadeStartsNothing() async throws {
        let center = center()
        let reader = MarkReader(accountId: Self.sam, keyTag: "sam")
        let clip = try clip()
        let client = APIClient(baseURL: base, authorizer: SigningOutAuthorizer { center.signOut(reader, of: self.partition) })
        await center.enqueue(clip, client: client, reader: reader)
        #expect(transport.requests.isEmpty && center.jobs.isEmpty && !exists(clip))
    }

    @Test func aRefusalForTheRulesNamesItsOwner() async throws {
        try await signIn("bwk_alex")
        let center = center()
        var asked: [UUID?] = []
        center.onTermsRequired = { asked.append($0.ownerId) }
        let clip = try clip()
        defer { UploadFiles.remove(clip.bodyFile) }
        try await enqueue(clip, in: center)
        try await signIn("bwk_sam", center)
        center.handle(.finished(.answer(clip.id, status: 403, body: Data(#"{"message":"Agree.","code":"terms-not-accepted"}"#.utf8))))
        #expect(asked == [Self.alex])
    }
}
