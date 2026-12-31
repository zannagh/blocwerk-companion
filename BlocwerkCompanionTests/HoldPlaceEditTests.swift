import Foundation
import Testing
@testable import Blocwerk

/// Which hold of a set and how mounted: what a save sends, what another product and another person's change do to it.
@MainActor
struct HoldPlaceEditTests {
    private let product = UUID()
    private let other = UUID()
    private let member = UUID()

    private func read(revision: Int? = 3, set: Bool = true) -> EditedHold {
        var hold = PanelHold(
            id: UUID(), x: 0.5, y: 0.5, radius: 0.02, shapePoints: nil, color: nil, hasProposedColor: false,
            category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)
        hold.revision = revision
        hold.productId = product
        if set {
            (hold.setMemberId, hold.mount) = (member, ["Bolt"])
        }
        return EditedHold(hold)
    }

    private func sent(_ update: PanelHoldUpdate) throws -> [String: Any] {
        let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(update))
        return try #require(object as? [String: Any])
    }

    /// An older instance says neither, and nothing about them is ever sent to it.
    @Test(arguments: [3, Int?.none])
    func untouchedTheyAreNotSent(revision: Int?) throws {
        let was = read(revision: revision, set: false)
        var hold = was
        hold.name = "Left"
        let body = try sent(hold.update(from: was))
        #expect(body["setMemberId"] == nil && body["mount"] == nil)
    }

    @Test(arguments: [3, Int?.none])
    func aChangeIsSentAndClearingSendsNull(revision: Int?) throws {
        let empty = read(revision: revision, set: false)
        var hold = empty
        (hold.setMemberId, hold.mount) = (member, ["Screw", "Bolt"])
        var body = try sent(hold.update(from: empty))
        #expect(body["setMemberId"] as? String == WallPaths.id(member))
        #expect(body["mount"] as? [String] == ["Screw", "Bolt"])
        let full = read(revision: revision)
        hold = full
        (hold.setMemberId, hold.mount) = (nil, nil)
        body = try sent(hold.update(from: full))
        #expect(body["setMemberId"] is NSNull && body["mount"] is NSNull)
    }

    @Test func anotherProductClearsBothAndTheSameWordsSaidAgainAreSent() throws {
        let was = read()
        var hold = was
        hold.productId = other
        #expect(hold.setMemberId == nil && hold.mount == nil)
        hold.mount = ["Bolt"]
        #expect(try sent(hold.update(from: was))["mount"] as? [String] == ["Bolt"])
    }

    @Test func replayKeepsMineAndTakesTheirsWhereOnlyTheyChanged() {
        let base = read()
        var mine = base
        mine.mount = ["Screw"]
        var now = base
        now.setMemberId = UUID()
        let (merged, clashed) = mine.replayed(from: base, onto: now)
        #expect(merged.mount == ["Screw"] && merged.setMemberId == now.setMemberId && !clashed)
    }

    @Test func theirProductKeepsWhatIsSaidOfIt() {
        let base = read()
        var mine = base
        mine.mount = ["Screw"]
        var now = base
        now.productId = other
        let (merged, clashed) = mine.replayed(from: base, onto: now)
        #expect(merged.productId == other && merged.mount == nil && clashed)
    }

    @Test func copyingTheProductCopiesTheMountingButNotWhichOfTheSet() {
        var source = read()
        source.mount = ["Screw"]
        var target = read(set: false)
        target.take([.product], of: source)
        #expect(target.mount == ["Screw"] && target.setMemberId == nil)
    }

    @Test func theTogglesKeepTheirOrderAndNoneIsNothingSaid() {
        #expect(HoldPlaceRows.mount(["Bolt"], "Screw", isOn: true) == ["Screw", "Bolt"])
        #expect(HoldPlaceRows.mount(["Bolt"], "Bolt", isOn: false) == nil)
        let one = read()
        var two = read()
        two.id = UUID()
        #expect(HoldPlaceRows.taken(two, in: [one, two]) == [member])
    }
}
