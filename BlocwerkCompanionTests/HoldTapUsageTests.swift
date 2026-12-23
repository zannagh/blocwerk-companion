import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// When the number of boulders of a hold is known. The wall has two photos; a hold in their overlap is on both, and the
/// boulder names the one on the left.
@MainActor
struct HoldTapUsageTests {
    private static let wallId = UUID()
    private static let left = HoldInventorySupport.centre
    private static let right = HoldInventorySupport.right
    private static let used = hold(on: left)
    private static let twin = hold(on: right)
    private static let pairs = [[used.id, twin.id]]

    private static func hold(on panel: WallDocumentPanel) -> HoldsDocumentHold {
        HoldInventorySupport.hold(nil, on: panel)
    }

    private static func data(photos: [WallDocumentPanel] = [left, right], readsBoulders: Bool = true) throws -> WallData {
        let boulders = """
            {"v":1,"wallId":"\(wallId)","boulders":[{"id":"\(UUID())","name":"Arete","generation":0,"isHistoric":false,\
            "isArchived":false,"createdAt":"2026-11-28T01:55:08.892473+00:00","setBy":"Pia","noMatch":false,\
            "kickboardFootholdsOn":false,"handsFollowFeet":true,"stats":{"ascents":0,"ratingCount":0},\
            "holds":[{"holdId":"\(used.id)","type":"Start","usage":"HandAndFoot"}]}]}
            """
        return WallData(
            wall: HoldInventorySupport.wall(photos),
            holds: HoldsDocument(v: 1, wallId: wallId, generation: 0, holds: [used, twin]),
            boulders: readsBoulders ? try DocumentDecoder.decode(BouldersDocument.self, from: Data(boulders.utf8)) : nil,
            comments: nil, mine: .none)
    }

    private func words(_ hold: HoldsDocumentHold, in model: WallViewModel) -> String {
        HoldTapPick(hold, of: HoldTap([hold]), counts: model.knowsUsage ? model.usageCounts : nil).words
    }

    @Test func aLinkedHoldCountsOnBothPhotos() async throws {
        let model = WallViewModel(wallId: Self.wallId)
        await model.load(from: LinkedWallSource(data: try Self.data(), pairs: Self.pairs))
        #expect(words(Self.used, in: model) == "used by 1 boulder")
        #expect(words(Self.twin, in: model) == "used by 1 boulder")
    }

    @Test func withoutTheLinksNothingIsSaidAboutTheNumber() async throws {
        let model = WallViewModel(wallId: Self.wallId)
        await model.load(from: LinkedWallSource(data: try Self.data(), pairs: nil))
        #expect(!model.knowsUsage)
        #expect(words(Self.twin, in: model).isEmpty && words(Self.used, in: model).isEmpty)
    }

    @Test func aWallThatHasNoLinksIsNotOneWhoseLinksAreUnknown() async throws {
        let model = WallViewModel(wallId: Self.wallId)
        await model.load(from: LinkedWallSource(data: try Self.data(), pairs: []))
        #expect(words(Self.twin, in: model) == "not used by a boulder")
    }

    @Test func aSinglePhotoNeedsNoLinks() async throws {
        let model = WallViewModel(wallId: Self.wallId)
        await model.load(from: LinkedWallSource(data: try Self.data(photos: [Self.left]), pairs: nil))
        #expect(words(Self.used, in: model) == "used by 1 boulder")
    }

    @Test func withoutTheBouldersNothingIsSaidAboutTheNumber() async throws {
        let model = WallViewModel(wallId: Self.wallId)
        await model.load(from: LinkedWallSource(data: try Self.data(readsBoulders: false), pairs: Self.pairs))
        #expect(!model.knowsUsage && words(Self.used, in: model).isEmpty)
    }

    @Test func linksReadOnceStayWhenALaterReadFails() async throws {
        let source = LinkedWallSource(data: try Self.data(), pairs: Self.pairs)
        let model = WallViewModel(wallId: Self.wallId)
        await model.load(from: source)
        source.pairs.withLock { $0 = nil }
        await model.load(from: source)
        #expect(words(Self.twin, in: model) == "used by 1 boulder")
        await model.reloadFacts(from: source)
        #expect(words(Self.twin, in: model) == "used by 1 boulder")
    }

    @Test func aReloadOfTheSameWallNeverShowsOtherCounts() async throws {
        let data = try Self.data()
        let model = WallViewModel(wallId: Self.wallId)
        await model.load(from: LinkedWallSource(data: data, pairs: Self.pairs))
        let before = model.usageCounts
        // What a load shows before its links are in.
        model.show(data)
        #expect(model.usageCounts == before && model.knowsUsage)
    }

    @Test func aPickedHoldStaysPickedWithWhatIsKnownNow() throws {
        let pick = HoldTapPick(Self.used, of: HoldTap([Self.used, Self.twin]), counts: nil)
        let again = try #require(pick.again(in: [Self.used], counts: [Self.used.id: 2]))
        #expect(again.hold.id == Self.used.id && again.words == "used by 2 boulders")
        #expect(pick.again(in: [Self.twin], counts: nil) == nil, "the hold is gone")
    }
}

/// One wall and its hold links; nil pairs are links that could not be read.
private final class LinkedWallSource: WallDataSource {
    let data: WallData
    let pairs: Mutex<[[UUID]]?>
    let cacheIdentity = "linked-\(UUID().uuidString)"

    init(data: WallData, pairs: [[UUID]]?) {
        self.data = data
        self.pairs = Mutex(pairs)
    }

    func wallSummaries() async throws -> [WallSummary] { [] }
    func wall(_ id: UUID) async throws -> WallData { data }
    func image(wallId: UUID, sha: String, width: Int) async throws -> Data { Data() }
    func facts(_ id: UUID) async -> WallFacts { WallFacts(linkPairs: pairs.withLock { $0 }) }
}
