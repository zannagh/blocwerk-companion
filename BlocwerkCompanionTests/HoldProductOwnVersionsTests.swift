import Foundation
import Testing
@testable import Blocwerk

/// Whether a wall shows its own version is asked once, and not at all of an instance without the route.
@MainActor
struct HoldProductOwnVersionsTests {
    private let wall = UUID()

    private func source(_ status: Int, _ body: String = "") -> (HTTPWallDataSource, URL) {
        let (session, base) = StubURLProtocol.session { _ in (status, Data(body.utf8)) }
        return (HTTPWallDataSource(client: APIClient(baseURL: base, session: session)), base)
    }

    @Test func theAnswerIsKeptPerWallAndProduct() async {
        let (source, base) = source(200, #"{"changedForWall":true}"#)
        let versions = HoldProductOwnVersions()
        let product = UUID()
        #expect(await versions.shows(product, wallId: wall, source: source))
        #expect(await versions.shows(product, wallId: wall, source: source))
        #expect(StubURLProtocol.recorded(for: base).count == 1)
        #expect(await versions.shows(UUID(), wallId: wall, source: source))
        #expect(StubURLProtocol.recorded(for: base).count == 2)
    }

    @Test func afterA404TheInstanceIsNotAskedAgain() async {
        let (old, base) = source(404)
        let versions = HoldProductOwnVersions()
        #expect(await versions.shows(UUID(), wallId: wall, source: old) == false)
        #expect(await versions.shows(UUID(), wallId: wall, source: old) == false)
        #expect(StubURLProtocol.recorded(for: base).count == 1)
    }

    @Test func aReadThatFailedIsAskedAgain() async {
        let (source, base) = source(500)
        let versions = HoldProductOwnVersions()
        let product = UUID()
        _ = await versions.shows(product, wallId: wall, source: source)
        _ = await versions.shows(product, wallId: wall, source: source)
        #expect(StubURLProtocol.recorded(for: base).count == 2)
    }
}
