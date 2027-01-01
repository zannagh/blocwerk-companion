import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// What is kept and said when the website refuses, is away or does not answer.
@MainActor
struct ScanLinkFailureTests {
    private let scan: ScanLinkScan
    private let member = FakeShapeServer.member

    init() throws {
        scan = try ScanLinkScan()
    }

    /// The instance's source with a send that fails, after the server took the shape or before.
    private func source(failing code: URLError.Code, afterArrival: Bool) -> ScanLinkSource {
        var source = ScanLinkSource.instance(scan.client)
        let send = source.send
        source.send = { glb, link in
            if afterArrival {
                _ = try await send(glb, link)
            }
            throw URLError(code)
        }
        return source
    }

    @Test func aFailedSecondLinkKeepsTheFirst() async {
        await scan.link(FakeShapeServer.product)
        let first = scan.linked
        scan.server.refusal.withLock { $0 = (409, "") }
        await scan.link(FakeShapeServer.product)
        #expect(scan.linked == first && scan.older.isEmpty)
    }

    @Test func offlineNothingIsLinkedAndSaidSo() async {
        let source = source(failing: .notConnectedToInternet, afterArrival: false)
        let model = ScanLinkModel(scanId: scan.id, library: scan.library, source: source)
        await model.load()
        await model.pick(UUID(uuidString: FakeShapeServer.product)!)
        model.memberId = UUID(uuidString: member)
        await model.send()
        #expect(model.failure == ScanLinkText.unreachable && scan.linked == nil)
    }

    @Test func aShapeThatArrivedWithoutAnAnswerIsLinked() async {
        await scan.link(FakeShapeServer.product, source: source(failing: .timedOut, afterArrival: true))
        #expect(scan.linked?.sha256 == scan.server.shapes.withLock { $0[FakeShapeServer.member] })
        #expect(scan.linked != nil)
    }

    @Test func aTimeoutWithoutAShapeSaysItMayHaveArrived() async {
        let model = ScanLinkModel(
            scanId: scan.id, library: scan.library, source: source(failing: .timedOut, afterArrival: false))
        await model.load()
        await model.pick(UUID(uuidString: FakeShapeServer.product)!)
        model.memberId = UUID(uuidString: member)
        await model.send()
        #expect(model.failure == ScanLinkText.unanswered && scan.linked == nil)
    }

    @Test func anOldShapeThatCannotBeRemovedIsKeptForAnotherTry() async {
        await scan.link(FakeShapeServer.product)
        var source = ScanLinkSource.instance(scan.client)
        let read = source.wallProduct
        let isAway = AwaySwitch()
        source.wallProduct = { wall, product in
            if isAway.isOn { throw URLError(.notConnectedToInternet) }
            return try await read(wall, product)
        }
        let model = ScanLinkModel(scanId: scan.id, library: scan.library, source: source)
        await model.load()
        await model.pick(UUID(uuidString: FakeShapeServer.product)!)
        model.memberId = UUID(uuidString: "9c000000-0000-4000-8000-000000000001")
        await model.send()
        #expect(scan.older.map(\.setMemberName) == ["3/4"])
        isAway.turnOff()
        #expect(await ScanLinkCleanup.run(scanId: scan.id, library: scan.library, source: source) == nil)
        #expect(scan.older.isEmpty)
        #expect(scan.server.shapes.withLock { Array($0.keys) } == ["9c000000-0000-4000-8000-000000000001"])
    }

    @Test func aRemovalNeedsTheShaItSent() async throws {
        await scan.link(FakeShapeServer.product)
        var mine = try #require(scan.linked)
        mine.sha256 = nil
        let source = ScanLinkSource.instance(scan.client)
        #expect(try await ScanLinkRemoval.remove(mine, source: source) == .replaced)
        #expect(scan.server.shapes.withLock { !$0.isEmpty })
    }

    @Test func aShapeSentBetweenTheReadAndTheRemovalStays() async throws {
        await scan.link(FakeShapeServer.product)
        let mine = try #require(scan.linked)
        var source = ScanLinkSource.instance(scan.client)
        let read = source.wallProduct
        source.wallProduct = { [server = scan.server] wall, product in
            let answer = try await read(wall, product)
            server.shapes.withLock { $0[FakeShapeServer.member] = "another" }
            return answer
        }
        #expect(try await ScanLinkRemoval.remove(mine, source: source) == .replaced)
        #expect(scan.server.shapes.withLock { $0[FakeShapeServer.member] } == "another")
    }

    @Test func theSharedScanNamesNoWallOrServer() async throws {
        await scan.link(FakeShapeServer.product)
        let item = try #require(scan.library.item(scan.id))
        let zip = try Data(contentsOf: try await HoldScanExport.file(.everything, of: item))
        #expect(zip.range(of: Data("scan.json".utf8)) != nil)
        #expect(zip.range(of: Data("The Attic".utf8)) == nil)
        #expect(zip.range(of: Data("\"link\"".utf8)) == nil)
    }

    @Test(arguments: [
        (409, "The wall changed at the same time. Try again."), (422, "The website does not take this model."),
        (429, "Too many tries. Wait a little, then try again."), (503, "The website had a problem. Try again later."),
    ])
    func eachRefusalHasItsWords(status: Int, words: String) {
        #expect(ScanLinkText.message(for: APIError.status(status)) == words)
    }
}
