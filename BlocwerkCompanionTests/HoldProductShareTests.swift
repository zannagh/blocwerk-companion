import Foundation
import Testing
import UIKit
@testable import Blocwerk

/// A wall's own product picture without an account: the demo wall and share links.
@MainActor
struct HoldProductShareTests {
    private let wall = UUID()
    private let product = HoldsDocumentProduct(
        id: UUID(), manufacturer: "m", name: "n", buyUrl: nil, imageSha: "aa", wallImageSha: "bb")
    private let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    private nonisolated static var picture: Data {
        Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhWpK"
            + "wQAAAABJRU5ErkJggg==")!
    }

    private func share(
        _ answers: @escaping @Sendable (URLRequest) -> (Int, Data)
    ) -> (ShareTokenWallDataSource, URL) {
        let (session, base) = StubURLProtocol.session(answers)
        let source = ShareTokenWallDataSource(
            instance: base, wallId: wall, name: "Demo", token: "rt_abc", session: session, root: root)
        return (source, base)
    }

    private func query(of url: URL?) -> [URLQueryItem] {
        url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
    }

    @Test func aShareLinkReadsTheWallsOwnPictureWithItsToken() async throws {
        let (source, base) = share { _ in (200, Self.picture) }
        #expect(await HoldProductImages().image(product, wallId: wall, source: source) != nil)
        let asked = try #require(StubURLProtocol.recorded(for: base).last?.url)
        #expect(asked.path() == "/api/hold-products/\(WallPaths.id(product.id))/image")
        #expect(query(of: asked) == [
            URLQueryItem(name: "wall", value: WallPaths.id(wall)), URLQueryItem(name: "v", value: "bb"),
            URLQueryItem(name: "token", value: "rt_abc"),
        ])
    }

    @Test func theDemoReaderAsksTheSameWay() async throws {
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path().hasSuffix("/image") == true ? (200, Self.picture) : (200, DemoAPITests.body)
        }
        let reader = DemoWallReader()
        reader.session = session
        reader.memory = DemoWallMemory(defaults: UserDefaults(suiteName: "demo-\(UUID().uuidString)")!)
        reader.cacheRoot = root
        reader.memoryCaches = WallMemoryCaches(images: WallImageCache(), products: HoldProductImages())
        await reader.load(instance: base)
        let source = try #require(reader.source)
        #expect(await HoldProductImages().image(product, wallId: source.wallId, source: source) != nil)
        let asked = StubURLProtocol.recorded(for: base).last?.url
        #expect(query(of: asked).contains(URLQueryItem(name: "token", value: "rt_abc")))
    }

    @Test func withoutTheWallsPictureTheSharedOneIsShown() async throws {
        let (source, base) = share { request in
            request.url?.query()?.contains("wall=") == true ? (404, Data()) : (200, Self.picture)
        }
        #expect(await HoldProductImages().image(product, wallId: wall, source: source) != nil)
        let asked = try #require(StubURLProtocol.recorded(for: base).last?.url)
        #expect(asked.query() == nil)
    }

    @Test func theTokenNeverGoesToAnotherHost() async throws {
        let authorizer = ShareTokenAuthorizer(wallId: wall, token: "rt_abc", instance: URL(string: "https://ours.test")!)
        let image = "/api/hold-products/\(WallPaths.id(product.id))/image?wall=\(WallPaths.id(wall))&v=bb"
        for address in [
            "https://other.test\(image)", "http://ours.test\(image)", "https://ours.test:8443\(image)",
            "https://other.test\(WallPaths.index(wall))",
            "https://ours.test/api/hold-products/\(WallPaths.id(product.id))/image",
            "https://ours.test\(image.replacing(WallPaths.id(wall), with: WallPaths.id(UUID())))",
        ] {
            let sent = try await authorizer.authorize(URLRequest(url: URL(string: address)!))
            #expect(!query(of: sent.url).contains { $0.name == "token" }, "\(address)")
        }
        let ours = try await authorizer.authorize(URLRequest(url: URL(string: "https://OURS.test\(image)")!))
        #expect(query(of: ours.url).contains { $0.name == "token" })
    }
}
