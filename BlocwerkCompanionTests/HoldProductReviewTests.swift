import Foundation
import Testing
@testable import Blocwerk

/// What the review of hold products found: the mounting through a replay, the wall's version in the editor, a set
/// nobody recorded.
@MainActor
struct HoldProductReviewTests {
    private let first = UUID()
    private let second = UUID()
    private let member = UUID()

    private var set: [HoldProductSetHold] {
        [HoldProductSetHold(id: member, name: "1/2"), HoldProductSetHold(id: second, name: "2/2")]
    }

    private func hold(mount: [String]?) -> EditedHold {
        var hold = PanelHold(
            id: UUID(), x: 0.5, y: 0.5, radius: 0.02, shapePoints: nil, color: nil, hasProposedColor: false,
            category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)
        hold.revision = 3
        (hold.productId, hold.mount) = (first, mount)
        return EditedHold(hold)
    }

    @Test func theSameNewProductMountedDifferentlyIsAClashNotALostChoice() {
        let base = hold(mount: ["Bolt"])
        var mine = base
        mine.productId = second
        mine.mount = ["Bolt"]
        var now = base
        now.productId = second
        now.mount = ["Screw"]
        let (merged, clashed) = mine.replayed(from: base, onto: now)
        #expect(merged.mount == ["Screw"] && clashed)
    }

    @Test func theSameNewProductKeepsMyMountingWhereTheySaidNone() {
        let base = hold(mount: ["Bolt"])
        var mine = base
        mine.productId = second
        mine.mount = ["Bolt"]
        var now = base
        now.productId = second
        let (merged, clashed) = mine.replayed(from: base, onto: now)
        #expect(merged.mount == ["Bolt"] && !clashed)
    }

    @Test func copyingOntoTheSameProductTakesTheOtherMounting() {
        var target = hold(mount: ["Bolt"])
        target.take([.product], of: hold(mount: ["Screw"]))
        #expect(target.mount == ["Screw"])
        target.take([.product], of: hold(mount: nil))
        #expect(target.mount == ["Screw"])
        #expect(LookPart.product.title == "Product and mounting")
    }

    private func product(changedForWall: Bool?) -> HoldProduct {
        var product = HoldProductSamples.jug
        product.set = set
        product.changedForWall = changedForWall
        return product
    }

    private func source(_ read: @escaping @Sendable (UUID) async throws -> HoldProduct) -> HoldProductSource {
        let shelf = HoldProductShelf.sample.source
        return HoldProductSource(
            manufacturers: shelf.manufacturers, products: shelf.products, product: read, add: shelf.add)
    }

    @Test func aPickedProductAsksNothingUntilTheWallsVersionIsThere() async {
        let picked = HoldProductRead.picked(product(changedForWall: false))
        #expect(picked.placement == .waiting)
        let failed = await picked.readingWall(from: source { _ in throw APIError.status(500) })
        #expect(failed.placement == .failed && failed.id == picked.id)
        let own = product(changedForWall: true)
        let read = await failed.readingWall(from: source { _ in own })
        #expect(read.placement == .ready(own))
    }

    @Test func anOlderInstancesProductNeitherWaitsNorFails() async {
        var old = product(changedForWall: nil)
        old.set = nil
        let picked = HoldProductRead.picked(old)
        #expect(picked.placement == .none)
        #expect(await picked.readingWall(from: source { _ in throw APIError.status(500) }).placement == .none)
        #expect(HoldProductRead(old).placement == .none)
    }

    @Test func aSetNobodyRecordedIsNotMissing() {
        #expect(HoldProductText.onWall(set, holds: [], unnumbered: 3) == "Set of 2, not recorded which ones")
        #expect(HoldProductText.onWall(set, holds: [member], unnumbered: 1) == "1 of 2 recorded")
        #expect(HoldProductText.onWall(set, holds: [member, second], unnumbered: 1) == "2 of 2 on this wall")
        #expect(HoldProductText.onWall(set, holds: [member], unnumbered: 0) == "1 of 2 on this wall\nMissing: 2/2")
    }
}
