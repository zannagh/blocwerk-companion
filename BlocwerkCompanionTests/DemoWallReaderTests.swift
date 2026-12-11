import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// Finding the demo wall: found, none, and the one last found while the instance cannot be asked.
@MainActor
struct DemoWallReaderTests {
    private func makeReader(_ session: URLSession, defaults: UserDefaults) -> DemoWallReader {
        let reader = DemoWallReader()
        reader.session = session
        reader.memory = DemoWallMemory(defaults: defaults)
        return reader
    }

    private static func defaults() -> UserDefaults {
        UserDefaults(suiteName: "demo-\(UUID().uuidString)")!
    }

    @Test func readsTheFoundWallWithItsToken() async throws {
        let (session, base) = StubURLProtocol.session { _ in (200, DemoAPITests.body) }
        let reader = makeReader(session, defaults: Self.defaults())
        await reader.load(instance: base)
        let source = try #require(reader.source)
        #expect(source.wallId == DemoAPITests.wallId)
        #expect(source.isReadOnly)
        #expect((source.http.client.authorizer as? ShareTokenAuthorizer)?.token == "rt_abc")
        #expect(source.cacheIdentity == WallCaches.demoPartition(for: base))
    }

    @Test func usesTheLastFoundDemoWhileTheInstanceCannotBeAsked() async throws {
        let defaults = Self.defaults()
        let (session, base) = StubURLProtocol.session { _ in (200, DemoAPITests.body) }
        await makeReader(session, defaults: defaults).load(instance: base)
        let offline = makeReader(OfflineURLProtocol.session(), defaults: defaults)
        await offline.load(instance: base)
        #expect(offline.source?.wallId == DemoAPITests.wallId)
        let fresh = makeReader(OfflineURLProtocol.session(), defaults: Self.defaults())
        await fresh.load(instance: base)
        #expect(fresh.state == .failed("The demo wall could not be loaded."))
        #expect(fresh.source == nil)
    }

    @Test func forgetsTheDemoWhenTheInstanceHasNone() async throws {
        let defaults = Self.defaults()
        let hasDemo = Mutex(true)
        let (session, base) = StubURLProtocol.session { _ in
            hasDemo.withLock { $0 } ? (200, DemoAPITests.body) : (404, Data())
        }
        let reader = makeReader(session, defaults: defaults)
        await reader.load(instance: base)
        #expect(DemoWallMemory(defaults: defaults).load(for: base) != nil)
        hasDemo.withLock { $0 = false }
        await reader.load(instance: base)
        #expect(reader.state == .missing)
        #expect(reader.source == nil)
        #expect(DemoWallMemory(defaults: defaults).load(for: base) == nil)
    }

    @Test func forgetDropsTheDemo() async throws {
        let defaults = Self.defaults()
        let (session, base) = StubURLProtocol.session { _ in (200, DemoAPITests.body) }
        let reader = makeReader(session, defaults: defaults)
        await reader.load(instance: base)
        reader.forget()
        #expect(reader.state == .idle)
        #expect(DemoWallMemory(defaults: defaults).load(for: base) == nil)
    }
}
