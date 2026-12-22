import Foundation
import Testing
@testable import Blocwerk

/// Signing out deletes the panel photos of the account that signs out, and the question counts only those.
@MainActor
struct PanelPhotoSignOutTests {
    private nonisolated static let alex = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a30")!
    private nonisolated static let sam = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a40")!

    private let auth: AuthStore
    private let credentials = InMemoryCredentialStore()
    private let base: URL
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

    private func signIn(_ key: String) async throws {
        try credentials.save(key, for: base)
        await auth.load(instance: base)
    }

    /// A wall with one photo of `owner` waiting.
    private func photo(of owner: PanelPhotoOwner?) throws -> PanelPhotoStore {
        let wall = UUID()
        let store = PanelPhotoStore(partition: partition, wallId: wall)
        var draft = PanelPhotoDraft(wallId: wall, owner: owner)
        draft.waiting = [try store.add(PanelPhotoSupport.jpeg())]
        try store.save(draft)
        return store
    }

    private func count(_ reader: LeavingReader) -> Int {
        PanelPhotoStore.photoCount(partition: partition, of: reader.photos)
    }

    @Test func alexsPhotosOutliveSamsSignOut() async throws {
        defer { PanelPhotoSupport.discardAll(partition: partition) }
        try await signIn("bwk_alex")
        let alexs = try photo(of: auth.panelPhotoOwner)
        // Alex's key stops working: nothing is deleted.
        auth.keyStoppedWorking("bwk_alex")
        #expect(alexs.photoCount == 1)

        try await signIn("bwk_sam")
        let sams = try photo(of: auth.panelPhotoOwner)
        let unnamed = try photo(of: nil)
        #expect(count(try await auth.leavingReader(on: base)) == 1)
        await auth.signOut()
        #expect(sams.load() == nil && sams.photoCount == 0)
        #expect(alexs.photoCount == 1 && unnamed.photoCount == 1)

        // Alex has another key now, and still their photos; their own sign-out deletes them.
        try await signIn("bwk_alex2")
        #expect(alexs.load()?.owner?.access(for: auth.panelPhotoOwner) == .mine)
        await auth.signOut()
        #expect(alexs.load() == nil && unnamed.photoCount == 1)
    }

    /// Nothing but photos waits there: the key is still read, or the count would be 0 and nobody asked.
    @Test func anInstanceThatIsNotOpenCountsAndDeletesOnlyItsOwn() async throws {
        defer { PanelPhotoSupport.discardAll(partition: partition) }
        try credentials.save("bwk_sam", for: base)
        let sams = try photo(of: PanelPhotoOwner(accountId: Self.sam, key: "bwk_sam"))
        let alexs = try photo(of: PanelPhotoOwner(accountId: Self.alex, key: "bwk_alex"))
        await auth.load(instance: URL(string: "https://other.test"))
        #expect(count(try await auth.leavingReader(on: base)) == 1)
        await auth.signOut(of: base)
        #expect(sams.load() == nil && alexs.photoCount == 1)
    }

    @Test func aKeyThatCannotBeReadDeletesNoPhotos() async throws {
        defer { PanelPhotoSupport.discardAll(partition: partition) }
        let auth = AuthStore(credentials: LockedCredentialStore(), authenticator: FakeWebAuthenticator.approving(code: "c"))
        let sams = try photo(of: PanelPhotoOwner(accountId: Self.sam, key: "bwk_sam"))
        await #expect(throws: CredentialStoreError.self) { try await auth.leavingReader(on: base) }
        await auth.signOut(of: base)
        #expect(sams.photoCount == 1)
    }

    /// Without a key nobody is known: a tag of "no key" must match nobody's photos.
    @Test func nobodySignedInDeletesNothing() throws {
        defer { PanelPhotoSupport.discardAll(partition: partition) }
        let left = try photo(of: PanelPhotoOwner(accountId: nil, key: nil))
        WallCaches.clear(for: base, signingOut: LeavingReader(key: nil))
        #expect(left.photoCount == 1)
    }
}
