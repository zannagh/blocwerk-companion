import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// Finding the demo wall: found, none, and the one last found while the instance cannot be asked. Each test keeps
/// the demo's files in a folder of its own and its own picture caches, so clearing never touches the app's or
/// another test's.
@MainActor
struct DemoWallReaderTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    private func makeReader(_ session: URLSession, defaults: UserDefaults) -> DemoWallReader {
        let reader = DemoWallReader()
        reader.session = session
        reader.memory = DemoWallMemory(defaults: defaults)
        reader.cacheRoot = root
        reader.memoryCaches = WallMemoryCaches(images: WallImageCache(), products: HoldProductImages())
        return reader
    }

    /// A file in each of the demo's folders, as reading the wall leaves them.
    private func saveDemoFiles(for instance: URL) -> WallCacheFolders {
        let folders = WallCaches.demoFolders(for: instance, root: root)
        for store in [folders.documents, folders.images, folders.scanFiles] {
            store.save(Data("x".utf8), for: "index-file")
        }
        return folders
    }

    private func isEmpty(_ folders: WallCacheFolders) -> Bool {
        [folders.documents, folders.images, folders.scanFiles].allSatisfy { $0.data(for: "index-file") == nil }
    }

    private static func body(wallId: UUID, token: String) -> Data {
        Data("""
            {"wallId":"\(WallPaths.id(wallId))","name":"Demo","readToken":"\(token)",
             "updatedAt":"2026-12-11T17:42:03+00:00"}
            """.utf8)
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
        #expect(fresh.state == .failed("\(base.host() ?? "") could not be reached."))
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
        let folders = saveDemoFiles(for: base)
        hasDemo.withLock { $0 = false }
        await reader.load(instance: base)
        #expect(reader.state == .missing)
        #expect(reader.source == nil)
        #expect(DemoWallMemory(defaults: defaults).load(for: base) == nil)
        #expect(isEmpty(folders))
    }

    @Test func forgetDropsTheDemo() async throws {
        let defaults = Self.defaults()
        let (session, base) = StubURLProtocol.session { _ in (200, DemoAPITests.body) }
        let reader = makeReader(session, defaults: defaults)
        await reader.load(instance: base)
        let folders = saveDemoFiles(for: base)
        reader.forget()
        #expect(reader.state == .idle)
        #expect(DemoWallMemory(defaults: defaults).load(for: base) == nil)
        #expect(isEmpty(folders))
    }

    @Test func aNewTokenKeepsTheFilesAndANewDemoWallDropsThem() async throws {
        let answer = Mutex(Self.body(wallId: DemoAPITests.wallId, token: "rt_one"))
        let (session, base) = StubURLProtocol.session { _ in (200, answer.withLock { $0 }) }
        let reader = makeReader(session, defaults: Self.defaults())
        await reader.load(instance: base)
        let folders = saveDemoFiles(for: base)
        answer.withLock { $0 = Self.body(wallId: DemoAPITests.wallId, token: "rt_two") }
        await reader.load(instance: base)
        #expect((reader.source?.http.client.authorizer as? ShareTokenAuthorizer)?.token == "rt_two")
        #expect(!isEmpty(folders))
        let newWall = UUID()
        answer.withLock { $0 = Self.body(wallId: newWall, token: "rt_three") }
        await reader.load(instance: base)
        #expect(reader.source?.wallId == newWall)
        #expect(isEmpty(folders))
    }

    @Test func aDemoFromAnEarlierRunIsForgottenWithTheFirstWall() async throws {
        let defaults = Self.defaults()
        let (session, base) = StubURLProtocol.session { _ in (200, DemoAPITests.body) }
        await makeReader(session, defaults: defaults).load(instance: base)
        let folders = saveDemoFiles(for: base)
        // The next run: nothing asked yet, the saved demo is still on this iPhone.
        let later = makeReader(session, defaults: defaults)
        #expect(later.state == .idle)
        later.forget(on: base)
        #expect(DemoWallMemory(defaults: defaults).load(for: base) == nil)
        #expect(isEmpty(folders))
    }

    @Test func theStubAnswersWithoutTheNetwork() async throws {
        let (session, base) = StubURLProtocol.session { _ in (500, Data()) }
        let reader = makeReader(session, defaults: Self.defaults())
        let demo = DemoWall(wallId: DemoAPITests.wallId, name: "Demo", readToken: "rt_stub", updatedAt: .now)
        reader.stub = (demo, FixtureWallDataSource(readOnlyWall: demo.wallId))
        #expect(reader.wallSource == nil)
        await reader.load(instance: base)
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
        #expect(reader.demo == demo)
        #expect(reader.wallSource?.isReadOnly == true)
        #expect(reader.wallSource?.cacheIdentity == "demo-fixtures")
    }

    @Test func forgetDropsAnAnswerStillOnItsWay() async throws {
        let defaults = Self.defaults()
        let (session, base) = HeldURLProtocol.session(answering: DemoAPITests.body)
        let reader = makeReader(session, defaults: defaults)
        let asking = Task { await reader.load(instance: base) }
        while HeldURLProtocol.waiting(at: base) == 0 {
            try await Task.sleep(for: .milliseconds(10))
        }
        reader.forget()
        HeldURLProtocol.release(base)
        await asking.value
        #expect(reader.state == .idle)
        #expect(reader.demo == nil)
        #expect(DemoWallMemory(defaults: defaults).load(for: base) == nil)
    }

    @Test func retryAsksAgainOnlyWhileFailedAndCountsTheFailures() async throws {
        let online = Mutex(false)
        let (session, base) = StubURLProtocol.session { _ in
            online.withLock { $0 } ? (200, DemoAPITests.body) : (503, Data())
        }
        let reader = makeReader(session, defaults: Self.defaults())
        await reader.retry()
        #expect(StubURLProtocol.recorded(for: base).isEmpty, "retry asked before anything was asked")
        await reader.load(instance: base)
        #expect(reader.failures == 1)
        #expect(reader.state == .failed(DemoWallReader.failureMessage(APIError.status(503), instance: base)))
        await reader.retry()
        #expect(reader.failures == 2)
        online.withLock { $0 = true }
        await reader.retry()
        #expect(reader.failures == 0)
        #expect(reader.demo?.wallId == DemoAPITests.wallId)
        let asked = StubURLProtocol.recorded(for: base).count
        await reader.retry()
        #expect(StubURLProtocol.recorded(for: base).count == asked, "retry asked again with the demo on screen")
    }

    @Test func theFailureSaysWhyWithoutRepeatingTheTitle() throws {
        let instance = try #require(URL(string: "https://blocwerk.app"))
        let offline = DemoWallReader.failureMessage(URLError(.notConnectedToInternet), instance: instance)
        #expect(offline == "blocwerk.app could not be reached.")
        let refused = DemoWallReader.failureMessage(APIError.status(500), instance: instance)
        #expect(refused.hasPrefix("blocwerk.app"))
        #expect(!refused.contains(SignedOutWallsView.failedTitle))
    }
}
