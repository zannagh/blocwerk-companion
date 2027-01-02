import Foundation
import Testing
@testable import Blocwerk

/// A download is broken off while it loads, and no URL cache keeps it.
@Suite(.timeLimit(.minutes(1)))
struct ProductModelLimitTests {
    private let shape = ProductModelRef(
        wallId: UUID(), productId: UUID(), setMember: nil, sha256: HTTPWallDataSource.sha256(Data("shape".utf8)),
        name: "Jug", member: nil)

    private func loader(
        _ how: String, cache: URLCache? = nil, longest: Duration = .seconds(30)
    ) -> ProductModelLoader {
        let (session, base) = TrickleURLProtocol.session(how, cache: cache)
        let root = URL.temporaryDirectory.appending(path: "product-models-\(UUID().uuidString)")
        var loader = ProductModelLoader(
            client: APIClient(baseURL: base, session: session),
            store: ProductModelStore(partition: "p", root: root))
        loader.longest = longest
        return loader
    }

    @Test(arguments: ["endless", "huge"])
    func moreThanFiveMegabytesIsBrokenOff(how: String) async {
        await #expect(throws: ProductModelLoadError.damaged) { try await loader(how).data(for: shape) }
    }

    @Test func aTrickleEndsAfterTheLongestTime() async {
        await #expect(throws: ProductModelLoadError.failed) {
            try await loader("slow", longest: .seconds(1)).data(for: shape)
        }
    }

    @Test func noURLCacheKeepsAShape() async throws {
        let cache = URLCache(memoryCapacity: 1 << 20, diskCapacity: 0)
        let loader = loader("cached", cache: cache)
        _ = try await loader.data(for: shape)
        try await Task.sleep(for: .milliseconds(200))
        let url = APIClient.url(for: ProductModelLoader.path(for: shape), on: loader.client.baseURL)
        #expect(cache.cachedResponse(for: URLRequest(url: url)) == nil)
    }
}
