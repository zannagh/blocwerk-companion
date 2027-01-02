import Foundation
import Testing
@testable import Blocwerk

/// Fetching, checking and keeping a model.
struct ProductModelLoaderTests {
    private typealias Samples = ProductModelSamples

    private let wallId = UUID()
    private let productId = UUID()

    private func ref(_ data: Data) -> ProductModelRef {
        ProductModelRef(
            wallId: wallId, productId: productId, setMember: nil, sha256: HTTPWallDataSource.sha256(data),
            name: "Jug", member: nil)
    }

    private func loader(
        _ root: URL, partition: String = "one", _ handler: @escaping StubURLProtocol.Handler
    ) -> (ProductModelLoader, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "key"), session: session)
        return (ProductModelLoader(client: client, store: ProductModelStore(partition: partition, root: root)), base)
    }

    private static func folder() -> URL {
        URL.temporaryDirectory.appending(path: "product-models-\(UUID().uuidString)")
    }

    /// The document names an address too; it is never used.
    @Test func asksTheInstancesModelRouteAndNothingTheDocumentNames() async throws {
        let glb = try Samples.glb()
        let sha = HTTPWallDataSource.sha256(glb)
        let model = #"{"url":"https://elsewhere.example/x.glb","sha256":"\#(sha)","bytes":10,"ownOfThisWall":false}"#
        let json = #"{"id":"\#(productId.uuidString)","manufacturer":"M","name":"Jug","models":[\#(model)]}"#
        let product = try DocumentDecoder.decode(HoldsDocumentProduct.self, from: Data(json.utf8))
        let shape = try #require(ProductModelRef.all(of: product, wallId: wallId).first)
        let (loader, base) = loader(Self.folder()) { _ in (200, glb) }

        _ = try await loader.data(for: shape)

        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
        #expect(request.url?.host() == base.host())
        #expect(request.url?.path() == "/api/v1/walls/\(WallPaths.id(wallId))/hold-products/\(WallPaths.id(productId))/model")
        #expect(request.url?.query() == "v=\(sha)")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer key")
    }

    @Test func aFileThatDoesNotHashAsSaidIsNeitherShownNorKept() async throws {
        let glb = try Samples.glb()
        let (loader, _) = loader(Self.folder()) { _ in (200, glb + Data([0])) }
        await #expect(throws: ProductModelLoadError.damaged) { try await loader.data(for: ref(glb)) }
        #expect(loader.store.data(for: ref(glb).sha256) == nil)
    }

    @Test func opensOfflineWhatWasOpenedBeforeAndSaysSoForTheRest() async throws {
        let glb = try Samples.glb()
        let root = Self.folder()
        let (online, _) = loader(root) { _ in (200, glb) }
        _ = try await online.data(for: ref(glb))
        let (offline, base) = loader(root) { _ in (StubURLProtocol.offline, Data()) }

        #expect(try await offline.data(for: ref(glb)) == glb)
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
        let other = try Samples.glb(picture: nil)
        await #expect(throws: ProductModelLoadError.notSaved) { try await offline.data(for: ref(other)) }
    }

    @Test(arguments: [(404, ProductModelLoadError.gone), (500, .failed), (StubURLProtocol.timedOut, .notSaved)])
    func saysWhatWentWrong(status: Int, expected: ProductModelLoadError) async throws {
        let (loader, _) = loader(Self.folder()) { _ in (status, Data()) }
        await #expect(throws: expected) { try await loader.data(for: ref(Data("x".utf8))) }
    }

    @Test func anotherInstancesModelsAreNotSeen() async throws {
        let glb = try Samples.glb()
        let root = Self.folder()
        let (one, _) = loader(root, partition: "one") { _ in (200, glb) }
        _ = try await one.data(for: ref(glb))
        #expect(ProductModelStore(partition: "two", root: root).data(for: ref(glb).sha256) == nil)
    }

    @MainActor @Test func signingOutRemovesThemWithTheOtherCaches() {
        let instance = URL(string: "https://\(UUID().uuidString.lowercased()).test")!
        let other = URL(string: "https://\(UUID().uuidString.lowercased()).test")!
        let mine = ProductModelStore(partition: WallCaches.partition(for: instance))
        let theirs = ProductModelStore(partition: WallCaches.partition(for: other))
        let data = Data("x".utf8)
        let sha = HTTPWallDataSource.sha256(data)
        mine.save(data, for: sha, since: mine.generation)
        theirs.save(data, for: sha, since: theirs.generation)

        WallCaches.clear(for: instance)

        #expect(mine.data(for: sha) == nil)
        #expect(theirs.data(for: sha) != nil)
        theirs.removeAll()
    }

    @Test func aDownloadThatOutlivesASignOutIsNotKept() {
        let store = ProductModelStore(partition: "p", root: Self.folder())
        let began = store.generation
        store.removeAll()
        let data = Data("x".utf8)
        store.save(data, for: HTTPWallDataSource.sha256(data), since: began)
        #expect(store.data(for: HTTPWallDataSource.sha256(data)) == nil)
    }

    @Test func theLongestUnusedGoFirstAcrossAllInstances() async throws {
        let root = Self.folder()
        let old = ProductModelStore(partition: "a", root: root, capBytes: 250)
        let new = ProductModelStore(partition: "b", root: root, capBytes: 250)
        let files = (1...3).map { Data(repeating: UInt8($0), count: 100) }
        let shas = files.map(HTTPWallDataSource.sha256)
        old.save(files[0], for: shas[0], since: old.generation)
        try await Task.sleep(for: .milliseconds(20))
        new.save(files[1], for: shas[1], since: new.generation)
        try await Task.sleep(for: .milliseconds(20))
        // Read again: it is now the newer of the two.
        #expect(old.data(for: shas[0]) != nil)
        try await Task.sleep(for: .milliseconds(20))
        new.save(files[2], for: shas[2], since: new.generation)

        #expect(new.data(for: shas[1]) == nil)
        #expect(old.data(for: shas[0]) != nil && new.data(for: shas[2]) != nil)
    }

    @Test func theCapIsAHundredMegabytes() {
        #expect(ProductModelStore(partition: "p").capBytes == 100 * 1024 * 1024)
    }
}
