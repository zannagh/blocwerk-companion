import Foundation
import Testing
@testable import Blocwerk

/// Linking a scan to a hold, against a fake server.
@MainActor
struct ScanLinkTests {
    private let server = FakeShapeServer()
    private let library: HoldScanLibrary
    private let scan: UUID
    /// One fake instance for the whole test.
    private let client: APIClient
    private let member = UUID(uuidString: FakeShapeServer.member)!
    private let product = UUID(uuidString: FakeShapeServer.product)!

    init() throws {
        let store = HoldScanStore(root: URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory))
        let item = try store.create(way: .looseObject, device: "iPhone", system: "26")
        try HoldModelSamples.model().write(to: item.folder.model)
        var record = item.record
        record.state = .computed
        try item.folder.write(record)
        library = HoldScanLibrary(store: store)
        scan = record.id
        client = server.client()
    }

    private func model() -> ScanLinkModel {
        ScanLinkModel(scanId: scan, library: library, source: .instance(client))
    }

    private var link: HoldScanLink? { library.item(scan)?.record.link }

    @Test func onlyWallsWhoseHoldsMayBeEditedAreOffered() async {
        let model = model()
        await model.load()
        #expect(model.walls?.map(\.name) == ["The Attic"])
        #expect(model.wall?.name == "The Attic")
    }

    @Test func aSetNeedsItsHoldBeforeItCanBeSent() async {
        let model = model()
        await model.load()
        await model.pick(product)
        #expect(!model.canLink)
        model.memberId = member
        #expect(model.canLink && !model.replaces)
    }

    @Test func linkingSendsAModelAndRemembersWhere() async throws {
        let model = model()
        await model.load()
        await model.pick(product)
        model.memberId = member
        await model.send()
        #expect(model.isDone && model.failure == nil)
        #expect(server.changes.withLock { $0 } == ["PUT \(FakeShapeServer.member)"])
        let sent = try #require(server.bodies.withLock { $0.first })
        #expect(sent.prefix(4) == Data("glTF".utf8))
        #expect(link?.sha256 == server.shapes.withLock { $0[FakeShapeServer.member] })
        #expect(link?.text == "Linked to Technical Crimp, 3/4, on The Attic")
        // Kept with the scan for the next start of the app.
        #expect(library.store.items().first?.record.link == link)
    }

    @Test func aRefusedSendKeepsItsWordsAndLinksNothing() async {
        server.refusal.withLock { $0 = (422, #"{"message":"That is not a model we take."}"#) }
        let model = model()
        await model.load()
        await model.pick(product)
        model.memberId = member
        await model.send()
        #expect(!model.isDone && model.failure == "That is not a model we take.")
        #expect(link == nil)
    }

    @Test func linkingElsewhereTakesTheOldShapeAway() async {
        for hold in [member, UUID(uuidString: "9c000000-0000-4000-8000-000000000001")!] {
            let model = model()
            await model.load()
            await model.pick(product)
            model.memberId = hold
            await model.send()
        }
        #expect(server.shapes.withLock { Array($0.keys) } == ["9c000000-0000-4000-8000-000000000001"])
        #expect(link?.setMemberName == "1/4")
    }

    @Test func unlinkLeavesAShapeSomebodyElseSentSince() async throws {
        let model = model()
        await model.load()
        await model.pick(product)
        model.memberId = member
        await model.send()
        let mine = try #require(link)
        server.shapes.withLock { $0[FakeShapeServer.member] = "another" }
        #expect(try await ScanLinkRemoval.remove(mine, source: model.source) == .replaced)
        #expect(!server.changes.withLock { $0 }.contains { $0.hasPrefix("DELETE") })
        server.shapes.withLock { $0[FakeShapeServer.member] = mine.sha256 }
        #expect(try await ScanLinkRemoval.remove(mine, source: model.source) == .removed)
        #expect(server.shapes.withLock { $0.isEmpty })
    }

    @Test(arguments: [
        (403, "You may not edit this wall's holds."), (413, ScanLinkText.tooLarge),
        (404, "The wall or the product is no longer there."),
    ])
    func refusalsWithoutWordsAreSaid(status: Int, words: String) async {
        server.refusal.withLock { $0 = (status, "") }
        let model = model()
        await model.load()
        await model.pick(product)
        model.memberId = member
        await model.send()
        #expect(model.failure == words)
    }

    @Test func aScanSavedBeforeLinksExistedStillReads() throws {
        var record = try #require(library.item(scan)).record
        record.link = nil
        let text = String(decoding: try JSONEncoder().encode(record), as: UTF8.self)
        #expect(!text.contains("\"link\""))
        #expect(try JSONDecoder().decode(HoldScanRecord.self, from: Data(text.utf8)) == record)
    }

    @Test func linkingNeedsAnInstanceThatTakesShapes() {
        func served(_ minor: Int) -> ServedContract {
            ServedContract(
                current: ContractVersion(major: 1, minor: minor), oldest: ContractVersion(major: 1, minor: 0))
        }
        #expect(!served(26).takesHoldModels)
        #expect(served(27).takesHoldModels)
    }
}
