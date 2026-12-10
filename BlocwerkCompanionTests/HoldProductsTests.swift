import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The holds document's pull, squeeze and products, the boulder page's holds list, and the directions in words.
struct HoldProductsTests {
    private static let wall = "5c97d764-de30-4729-876a-057113711c6a"
    private static let euro = UUID(uuidString: "9B000000-0000-4000-8000-000000000001")!
    private static let atomik = UUID(uuidString: "9B000000-0000-4000-8000-000000000002")!
    private static let pending = UUID(uuidString: "9B000000-0000-4000-8000-000000000003")!

    private static func hold(_ n: Int, product: UUID? = nil, extra: String = "") -> String {
        let productField = product.map { ", \"product\": \"\($0.uuidString.lowercased())\"" } ?? ""
        return """
        { "id": "7a000000-0000-4000-8000-00000000000\(n)", "panelId": null, "generation": 1, "x": 0.5, "y": 0.5,
          "radius": 0.02, "color": null, "category": "Hand", "handType": null, "onKickboard": false, "virtual": false,
          "kept": false, "stackedOn": null, "shape": null, "control": null, "holes": null\(productField)\(extra) }
        """
    }

    private static func id(_ n: Int) -> UUID {
        UUID(uuidString: "7a000000-0000-4000-8000-00000000000\(n)")!
    }

    private static let document = """
    { "v": 1, "wallId": "\(wall)", "generation": 1, "holds": [
      \(hold(1, product: euro, extra: #", "pull": { "dx": 0, "dy": 0.05 }"#)),
      \(hold(2, product: euro, extra: #", "squeeze": { "dx": 0.04, "dy": 0 }"#)),
      \(hold(3, product: atomik)), \(hold(4)), \(hold(5, product: pending)),
      \(hold(6, product: UUID(uuidString: "9B000000-0000-4000-8000-0000000000FF")!)), \(hold(7, product: atomik)) ],
      "products": [
        { "id": "\(euro.uuidString.lowercased())", "manufacturer": "euroholds", "name": "Jug 3",
          "buyUrl": "https://example.com/jug", "imageSha": "abc123" },
        { "id": "\(atomik.uuidString.lowercased())", "manufacturer": "Atomik", "name": "Pinch L",
          "buyUrl": "javascript:alert(1)", "imageSha": null },
        { "id": "\(pending.uuidString.lowercased())", "manufacturer": "Atomik", "name": "Edge" } ] }
    """

    private func decoded() throws -> HoldsDocument {
        try DocumentDecoder.decode(HoldsDocument.self, from: Data(Self.document.utf8))
    }

    @Test func theDocumentCarriesPullSqueezeAndProducts() throws {
        let document = try decoded()
        #expect(document.holds[0].pull == DocumentPoint(dx: 0, dy: 0.05) && document.holds[0].squeeze == nil)
        #expect(document.holds[1].squeeze == DocumentPoint(dx: 0.04, dy: 0) && document.holds[1].pull == nil)
        #expect(document.holds[0].product == Self.euro && document.holds[3].product == nil)
        #expect(document.products?.count == 3)
        // An unapproved product comes by its name only.
        let edge = try #require(document.products?.first { $0.id == Self.pending })
        #expect(edge.buyUrl == nil && edge.imageSha == nil)
    }

    @Test func anOlderDocumentHasNoneAndListsNothing() throws {
        let json = #"{ "v": 1, "wallId": "\#(Self.wall)", "generation": 1, "holds": [ \#(Self.hold(1)) ] }"#
        let document = try DocumentDecoder.decode(HoldsDocument.self, from: Data(json.utf8))
        #expect(document.products == nil)
        #expect(document.holds[0].pull == nil && document.holds[0].squeeze == nil && document.holds[0].product == nil)
        #expect(HoldProductRow.rows(holdIds: [Self.id(1)], holds: document).isEmpty)
        #expect(HoldProductRow.rows(holdIds: [Self.id(1)], holds: nil).isEmpty)
    }

    @Test func theListGroupsTheBouldersHoldsByProduct() throws {
        let boulder: Set<UUID> = [Self.id(1), Self.id(2), Self.id(3), Self.id(4), Self.id(5), Self.id(6)]
        let rows = HoldProductRow.rows(holdIds: boulder, holds: try decoded())
        // By manufacturer without case, then name; hold 7 is not the boulder's, hold 6 names an unlisted product.
        #expect(rows.map(\.product.name) == ["Edge", "Pinch L", "Jug 3"])
        #expect(rows.map(\.count) == [1, 1, 2])
        #expect(rows[2].buyURL == URL(string: "https://example.com/jug"))
        #expect(rows[1].buyURL == nil, "only http and https links")
        #expect(rows[0].buyURL == nil)
        #expect(BoulderHoldProductsCard.label(rows[2]) == "euroholds Jug 3, 2 holds")
        #expect(HoldProductImages.key(rows[2].product) == "product-9b000000-0000-4000-8000-000000000001-abc123")
        #expect(HoldProductImages.key(rows[0].product) == nil)
    }

    @Test func aBoulderWithoutProductsListsNothing() throws {
        #expect(HoldProductRow.rows(holdIds: [Self.id(4)], holds: try decoded()).isEmpty)
    }

    @Test func directionsReadInWordsOnThePhoto() {
        #expect(HoldPullWords.pull(DocumentPoint(dx: 0, dy: 0.05), aspect: 1.5) == "pulled down")
        #expect(HoldPullWords.pull(DocumentPoint(dx: 0.05, dy: 0), aspect: 1.5) == "pulled right")
        #expect(HoldPullWords.pull(DocumentPoint(dx: -0.03, dy: -0.03), aspect: 1) == "pulled up and left")
        // The same fractions read differently on a wide and a tall photo.
        #expect(HoldPullWords.pull(DocumentPoint(dx: 0.01, dy: 0.02), aspect: 2) == "pulled down and right")
        #expect(HoldPullWords.pull(DocumentPoint(dx: 0.01, dy: 0.02), aspect: 0.5) == "pulled down")
        #expect(HoldPullWords.pull(DocumentPoint(dx: 0, dy: 0), aspect: 1) == nil)
        #expect(HoldPullWords.squeeze(DocumentPoint(dx: 0.04, dy: 0), aspect: 1) == "pinch, squeezed side to side")
        #expect(HoldPullWords.squeeze(DocumentPoint(dx: 0, dy: 0.04), aspect: 1) == "pinch, squeezed top to bottom")
        #expect(HoldPullWords.squeeze(DocumentPoint(dx: 0.03, dy: 0.03), aspect: 1) == "pinch, squeezed diagonally")
    }

    @Test func aBoulderHoldIsLabelledWithItsRoleAndDirection() throws {
        let holds = try decoded().holds
        let roles = [Self.id(1): HoldRole(kind: .start, usage: .handAndFoot)]
        #expect(HoldPullWords.label(holds[0], role: roles[Self.id(1)], aspect: 1) == "Start hold, pulled down")
        #expect(HoldPullWords.label(holds[1], role: nil, aspect: 1) == "Hold, pinch, squeezed side to side")
        #expect(HoldPullWords.label(holds[3], role: nil, aspect: 1) == nil)
        #expect(HoldPullWords.summary(Array(holds.prefix(4)), roles: roles, aspect: 1)
            == "Start hold, pulled down. Hold, pinch, squeezed side to side")
    }

    @Test func aPictureKeepsItsAspectInTheThumbnail() {
        #expect(HoldProductImages.thumbnailSize(for: CGSize(width: 800, height: 400)) == CGSize(width: 144, height: 72))
        #expect(HoldProductImages.thumbnailSize(for: CGSize(width: 300, height: 900)) == CGSize(width: 48, height: 144))
        #expect(HoldProductImages.thumbnailSize(for: CGSize(width: 100, height: 50)) == CGSize(width: 100, height: 50))
        #expect(HoldProductImages.thumbnailSize(for: .zero) == CGSize(width: 144, height: 144))
    }

    @Test func aLongSummaryIsCutAfterSixHolds() throws {
        let marked = try decoded().holds[0]
        let holds = Array(repeating: marked, count: 9)
        let summary = try #require(HoldPullWords.summary(holds, roles: [:], aspect: 1))
        #expect(summary.components(separatedBy: "Hold, pulled down").count - 1 == 6)
        #expect(summary.hasSuffix("Hold, pulled down. And 3 more"))
        #expect(HoldPullWords.summary(Array(holds.prefix(6)), roles: [:], aspect: 1)?.contains("more") == false)
    }
}
