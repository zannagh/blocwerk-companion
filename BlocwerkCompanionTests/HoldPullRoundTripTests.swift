import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// What was not changed of the pull direction, squeeze axis and product (read-only here) is not sent with a batch, so the
/// instance keeps it, and the editor keeps it on its holds across a save.
@MainActor
struct HoldPullRoundTripTests {
    private let panel = UUID(uuidString: "7A000000-0000-4000-8000-0000000000A1")!
    private static let product = UUID(uuidString: "9B000000-0000-4000-8000-000000000001")!

    /// A panel hold read as the instance answers it, with the new fields; `revision` nil reads as an older instance.
    private static func read(_ id: String, revision: Int?) throws -> PanelHold {
        let json = """
        { "id": "\(id)", "x": 0.4, "y": 0.5, "radius": 0.03, "shapePoints": null, "shapeControlPoints": null,
          "name": null, "color": "blue", "hasProposedColor": false, "category": "Hand", "material": null,
          "handType": "Pinch", "isOnKickboard": false, "isAutoDetected": true, "confidence": 0.9, "needsReview": false,
          "isVirtual": false, "stackedOnHoldId": null\(revision.map { ", \"revision\": \($0)" } ?? ""),
          "pull": { "dx": 0, "dy": 0.05 }, "productId": "\(product.uuidString.lowercased())",
          "squeeze": { "dx": 0.04, "dy": 0 } }
        """
        return try DocumentDecoder.decode(PanelHold.self, from: Data(json.utf8))
    }

    /// Every key anywhere in the encoded body.
    private static func keys(_ value: Any) -> Set<String> {
        if let object = value as? [String: Any] {
            return object.reduce(into: Set(object.keys)) { $0.formUnion(keys($1.value)) }
        }
        if let array = value as? [Any] {
            return array.reduce(into: []) { $0.formUnion(keys($1)) }
        }
        return []
    }

    @Test func thePanelReadCarriesThem() throws {
        let hold = try Self.read("7a000000-0000-4000-8000-000000000001", revision: 3)
        #expect(hold.pull == DocumentPoint(dx: 0, dy: 0.05))
        #expect(hold.squeeze == DocumentPoint(dx: 0.04, dy: 0))
        #expect(hold.productId == Self.product)
        let edited = EditedHold(hold)
        #expect(edited.pull == hold.pull && edited.squeeze == hold.squeeze && edited.productId == Self.product)
    }

    @Test func anOlderInstanceReadsWithoutThem() throws {
        let json = """
        { "id": "7a000000-0000-4000-8000-000000000001", "x": 0.4, "y": 0.5, "radius": 0.03, "shapePoints": null,
          "color": null, "hasProposedColor": false, "category": "Hand", "material": null, "handType": null,
          "isOnKickboard": false, "needsReview": false, "isVirtual": false }
        """
        let hold = try DocumentDecoder.decode(PanelHold.self, from: Data(json.utf8))
        #expect(hold.pull == nil && hold.squeeze == nil && hold.productId == nil)
    }

    @Test(arguments: [3, nil] as [Int?])
    func aBatchSaveNeverSendsThemAndKeepsThem(revision: Int?) async throws {
        let ids = ["7a000000-0000-4000-8000-000000000001", "7a000000-0000-4000-8000-000000000002"]
        let loaded = try ids.map { try Self.read($0, revision: revision) }
        let sent = Mutex<[PanelHoldBatch]>([])
        let model = HoldEditorModel(panelId: panel, source: PanelHoldSource(
            load: { _ in loaded },
            save: { _, batch in
                sent.withLock { $0.append(batch) }
                // The instance answers with the panel's holds as it kept them.
                return .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: loaded))
            }))
        await model.load()
        let first = loaded[0].id
        let second = loaded[1].id
        model.change(first) { $0.color = "red"; $0.x = 0.45 }
        model.change(second) { $0.handType = "Crimp"; $0.category = "Foot" }
        model.toggleMarked(second)
        await model.save()

        let batch = try #require(sent.withLock { $0.first })
        #expect(batch.updated.map(\.id) == [first, second])
        let body = try JSONSerialization.jsonObject(with: JSONEncoder().encode(batch))
        let written = Self.keys(body)
        #expect(written.isDisjoint(with: ["pull", "squeeze", "productId", "product"]), "sent \(written)")
        for hold in model.holds {
            #expect(hold.pull == DocumentPoint(dx: 0, dy: 0.05))
            #expect(hold.squeeze == DocumentPoint(dx: 0.04, dy: 0))
            #expect(hold.productId == Self.product)
        }
    }

    @Test func aSourceThatAnswersNoHoldsKeepsThemOnTheEditedHolds() async throws {
        let loaded = [try Self.read("7a000000-0000-4000-8000-000000000001", revision: 2)]
        let model = HoldEditorModel(panelId: panel, source: PanelHoldSource(
            load: { _ in loaded }, save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        model.change(loaded[0].id) { $0.radius = 0.05 }
        await model.save()
        let hold = try #require(model.holds.first)
        #expect(hold.radius == 0.05)
        #expect(hold.pull == loaded[0].pull && hold.squeeze == loaded[0].squeeze && hold.productId == Self.product)
    }
}
