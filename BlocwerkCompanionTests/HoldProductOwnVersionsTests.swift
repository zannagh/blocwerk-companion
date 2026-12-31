import Foundation
import Testing
@testable import Blocwerk

/// Whether a wall shows its own version: who is asked, how often, and when an answer is forgotten.
@MainActor
struct HoldProductOwnVersionsTests {
    private let wall = UUID()
    private let new = ServedContract(
        current: ContractVersion(major: 1, minor: 25), oldest: ContractVersion(major: 1, minor: 0))
    private let old = ServedContract(
        current: ContractVersion(major: 1, minor: 24), oldest: ContractVersion(major: 1, minor: 0))

    private func source(_ status: Int, _ body: String = "") -> (HTTPWallDataSource, URL) {
        let (session, base) = StubURLProtocol.session { _ in (status, Data(body.utf8)) }
        return (HTTPWallDataSource(client: APIClient(baseURL: base, session: session)), base)
    }

    @Test func theAnswerIsKeptPerWallAndProduct() async {
        let (source, base) = source(200, #"{"changedForWall":true}"#)
        let versions = HoldProductOwnVersions()
        let product = UUID()
        #expect(await versions.shows(product, wallId: wall, source: source, served: new))
        #expect(await versions.shows(product, wallId: wall, source: source, served: new))
        #expect(StubURLProtocol.recorded(for: base).count == 1)
        #expect(await versions.shows(UUID(), wallId: wall, source: source, served: new))
        #expect(StubURLProtocol.recorded(for: base).count == 2)
    }

    @Test func anOlderOrSilentInstanceIsNotAsked() async {
        let (source, base) = source(200, #"{"changedForWall":true}"#)
        let versions = HoldProductOwnVersions()
        #expect(await versions.shows(UUID(), wallId: wall, source: source, served: old) == false)
        #expect(await versions.shows(UUID(), wallId: wall, source: source, served: nil) == false)
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
    }

    @Test func a404IsOneProductsAlone() async {
        let (gone, base) = source(404)
        let versions = HoldProductOwnVersions()
        let product = UUID()
        #expect(await versions.shows(product, wallId: wall, source: gone, served: new) == false)
        #expect(await versions.shows(product, wallId: wall, source: gone, served: new) == false)
        #expect(await versions.shows(UUID(), wallId: wall, source: gone, served: new) == false)
        #expect(StubURLProtocol.recorded(for: base).count == 2)
    }

    @Test func aReadThatFailedIsAskedAgain() async {
        let (source, base) = source(500)
        let versions = HoldProductOwnVersions()
        let product = UUID()
        _ = await versions.shows(product, wallId: wall, source: source, served: new)
        _ = await versions.shows(product, wallId: wall, source: source, served: new)
        #expect(StubURLProtocol.recorded(for: base).count == 2)
    }

    @Test func readingTheWallsDocumentsForgetsItsAnswers() async {
        let (session, base) = StubURLProtocol.session { request in
            let isIndex = request.url?.path().hasSuffix("/docs") == true
            return (200, Data((isIndex ? #"{"cursor":"a","docs":[]}"# : #"{"changedForWall":true}"#).utf8))
        }
        let source = HTTPWallDataSource(client: APIClient(baseURL: base, session: session))
        let versions = HoldProductOwnVersions.shared
        let product = UUID()
        _ = await versions.shows(product, wallId: wall, source: source, served: new)
        let age = versions.ages[wall] ?? 0
        // No wall document in this index: the read fails after the index, which is all it takes.
        _ = try? await source.wall(wall)
        #expect(versions.ages[wall] == age + 1)
        _ = await versions.shows(product, wallId: wall, source: source, served: new)
        // Only the product's own asks: the wall read's other requests may still be arriving.
        let asks = StubURLProtocol.recorded(for: base).filter { $0.url?.path().contains("/hold-products/") == true }
        #expect(asks.count == 2)
    }

    @Test func savingAHoldsProductIsToldAndAnotherSaveIsNot() async {
        let hold = PanelHold(
            id: UUID(), x: 0.5, y: 0.5, radius: 0.02, shapePoints: nil, color: nil, hasProposedColor: false,
            category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in [hold] },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        var told = 0
        model.onProductSaved = { told += 1 }
        await model.load()
        model.change(hold.id) { $0.category = "Foot" }
        await model.save()
        #expect(told == 0)
        model.change(hold.id) { $0.productId = UUID() }
        await model.save()
        #expect(told == 1)
    }
}
