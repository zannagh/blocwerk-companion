import Foundation
import Testing
@testable import Blocwerk

/// A wall's hold inventory, grouped from the holds document: counts, panels, order, filter and totals. The cases are
/// the web's `HoldInventoryTests`, on the same documents.
struct HoldInventoryTests {
    private typealias Support = HoldInventorySupport

    private let jug = Support.jug
    private let crimp = Support.crimp
    private let pinch = Support.pinch
    private let centre = Support.centre
    private let right = Support.right

    @Test func holdsAreGroupedByProductMostFirst() {
        let inventory = HoldInventory(
            holds: Support.document([
                (jug, centre), (crimp, centre), (jug, right), (jug, centre), (nil, right), (pinch, centre)
            ]),
            panels: [centre, right])

        #expect(inventory.groups.map(\.product) == [jug, crimp, pinch])
        #expect(inventory.groups.map(\.count) == [3, 1, 1])
        #expect(inventory.holdCount == 6 && inventory.productCount == 3)
        #expect(inventory.manufacturers == ["Euro Holds", "Kilter"])
    }

    @Test func eachGroupSaysHowManyOnEachPanelByThePanelsName() {
        let inventory = HoldInventory(
            holds: Support.document([(jug, centre), (jug, right), (jug, centre), (jug, nil)]), panels: [centre, right])

        #expect(inventory.groups.count == 1)
        #expect(inventory.groups.first?.panels == [
            HoldInventoryPanelCount(panel: "Centre panel", count: 2),
            HoldInventoryPanelCount(panel: "Not on a photo", count: 1),
            HoldInventoryPanelCount(panel: "Right panel", count: 1)
        ])
    }

    @Test func aWallOfOnePhotoListsNoPanels() {
        #expect(HoldInventory(holds: Support.document([(jug, centre)]), panels: [centre]).groups.first?.panels == [])
        #expect(HoldInventory(holds: Support.document([(jug, nil)]), panels: []).groups.first?.panels == [])
        #expect(HoldInventory(holds: Support.document([(jug, nil)]), panels: nil).groups.first?.panels == [])
    }

    @Test func keptHoldsAreLeftOutAsTheWallViewLeavesThemOut() {
        let document = HoldsDocument(
            v: 1, wallId: UUID(), generation: 0,
            holds: [Support.hold(jug, on: centre), Support.hold(jug, on: centre, kept: true)], products: [jug])

        let inventory = HoldInventory(holds: document, panels: [centre])

        #expect(inventory.holdCount == 1 && inventory.groups.first?.count == 1)
    }

    @Test func aHoldNamingAProductTheDocumentDoesNotListIsInNoGroup() {
        var document = Support.document([(jug, centre)])
        document.products = []

        let inventory = HoldInventory(holds: document, panels: [centre])

        #expect(inventory.groups.isEmpty)
        #expect(inventory.holdCount == 1)
    }

    @Test func sortingByFewestOrByNameAndFilteringByManufacturer() {
        let inventory = HoldInventory(
            holds: Support.document([
                (jug, centre), (jug, centre), (crimp, centre), (pinch, centre), (pinch, centre), (pinch, centre)
            ]),
            panels: [centre])

        #expect(inventory.shown(manufacturer: nil, sort: .mostFirst).map(\.product) == [pinch, jug, crimp])
        #expect(inventory.shown(manufacturer: nil, sort: .fewestFirst).map(\.product) == [crimp, jug, pinch])
        #expect(inventory.shown(manufacturer: "", sort: .name).map(\.product) == [crimp, jug, pinch])
        #expect(inventory.shown(manufacturer: "euro holds", sort: .mostFirst).map(\.product) == [jug, crimp])
        #expect(inventory.shown(manufacturer: "Nobody", sort: .mostFirst).isEmpty)
    }

    @Test func aWallWithoutHoldsHasNothingAndOneWithoutProductsHasOnlyItsCount() {
        #expect(HoldInventory(holds: nil, panels: nil).holdCount == 0)
        #expect(HoldInventory(holds: Support.document([]), panels: [centre]).holdCount == 0)

        let none = HoldInventory(holds: Support.document([(nil, centre), (nil, centre)]), panels: [centre])
        #expect(none.holdCount == 2 && none.productCount == 0 && none.manufacturers.isEmpty)
    }

    @Test func equalCountsFallBackToManufacturerThenNameWithoutCase() {
        let lower = HoldsDocumentProduct(id: UUID(), manufacturer: "euro holds", name: "apex", buyUrl: nil, imageSha: nil)
        let inventory = HoldInventory(
            holds: Support.document([(pinch, centre), (jug, centre), (lower, centre), (crimp, centre)]), panels: [centre])

        #expect(inventory.groups.map(\.product) == [lower, crimp, jug, pinch])
        // One manufacturer whatever its case, in the spelling listed first.
        #expect(inventory.manufacturers == ["euro holds", "Kilter"])
        #expect(inventory.shown(manufacturer: "EURO HOLDS", sort: .name).map(\.product) == [lower, crimp, jug])
    }

    @Test func theOrdersAreTheWebsOrdinalOnes() {
        #expect(HoldInventoryOrder.ordinal("Centre panel", "Not on a photo") < 0)
        #expect(HoldInventoryOrder.ordinal("Panel 2", "Panel 10") > 0)
        #expect(HoldInventoryOrder.ordinal("a", "ab") < 0 && HoldInventoryOrder.ordinal("a", "a") == 0)
        #expect(HoldInventoryOrder.ordinal("Z", "a") < 0 && HoldInventoryOrder.ignoringCase("Z", "a") > 0)
        #expect(HoldInventoryOrder.sameIgnoringCase("Kilter", "KILTER"))
    }

    @Test func theWordsAreTheWebs() {
        let inventory = HoldInventory(
            holds: Support.document([(jug, centre), (jug, right), (jug, centre), (nil, nil)]), panels: [centre, right])

        #expect(HoldInventoryText.totals(inventory) == "4 holds · 1 product · 1 manufacturer")
        #expect(HoldInventoryText.holds(1) == "1 hold" && HoldInventoryText.holds(12) == "12 holds")
        #expect(HoldInventoryText.panels(inventory.groups[0].panels) == "Centre panel 2 · Right panel 1")
        #expect(HoldInventoryText.panels([]) == nil)
        #expect(HoldInventoryText.label(inventory.groups[0]) == "Euro Holds Jug, 3 holds, Centre panel 2 · Right panel 1")
    }

    @Test(arguments: ["javascript:alert(1)", "ftp://example.com/jug", "example.com/jug", "https://", "   "])
    func aLinkThatIsNoWebAddressIsNotOffered(_ link: String) {
        let product = HoldsDocumentProduct(id: UUID(), manufacturer: "X", name: "Y", buyUrl: link, imageSha: nil)

        #expect(HoldInventoryGroup(product: product, count: 1, panels: []).buyURL == nil)
    }

    @Test func theBuyLinkIsAnHTTPAddressWhateverItsCaseOrPadding() {
        func url(_ link: String?) -> String? {
            let product = HoldsDocumentProduct(id: UUID(), manufacturer: "X", name: "Y", buyUrl: link, imageSha: nil)
            return HoldInventoryGroup(product: product, count: 1, panels: []).buyURL?.absoluteString
        }

        #expect(HoldInventoryGroup(product: jug, count: 1, panels: []).buyURL?.absoluteString == "https://example.com/jug")
        #expect(url("HTTPS://example.com/jug") == "HTTPS://example.com/jug")
        #expect(url("http://example.com/jug") == "http://example.com/jug")
        #expect(url("  https://example.com/jug \n") == "https://example.com/jug")
        #expect(url(nil) == nil)
    }

    @Test func caseIsIgnoredOneCharacterAtATimeAsOnTheWeb() {
        // "ß" has no single upper-case character, so it stays: after "S", and not the same as "SS".
        #expect(HoldInventoryOrder.ignoringCase("Maß", "Mast") > 0)
        #expect(!HoldInventoryOrder.sameIgnoringCase("Straße", "STRASSE"))
        #expect(HoldInventoryOrder.sameIgnoringCase("Straße", "STRAßE"))
        #expect(HoldInventoryOrder.sameIgnoringCase("Éclat", "éCLAT"))

        let strasse = HoldsDocumentProduct(id: UUID(), manufacturer: "Straße", name: "A", buyUrl: nil, imageSha: nil)
        let upper = HoldsDocumentProduct(id: UUID(), manufacturer: "STRASSE", name: "B", buyUrl: nil, imageSha: nil)
        let mast = HoldsDocumentProduct(id: UUID(), manufacturer: "Mast", name: "C", buyUrl: nil, imageSha: nil)
        let mass = HoldsDocumentProduct(id: UUID(), manufacturer: "Maß", name: "D", buyUrl: nil, imageSha: nil)
        let inventory = HoldInventory(
            holds: Support.document([(strasse, centre), (mass, centre), (upper, centre), (mast, centre)]), panels: [centre])

        #expect(inventory.groups.map(\.product) == [mast, mass, upper, strasse])
        #expect(inventory.manufacturers == ["Mast", "Maß", "STRASSE", "Straße"])
        #expect(inventory.shown(manufacturer: "STRASSE", sort: .name).map(\.product) == [upper])
    }

    @Test func productsEqualInCountAndNameKeepTheOrderTheHoldsNameThemIn() {
        let first = HoldsDocumentProduct(id: UUID(), manufacturer: "Euro Holds", name: "Jug", buyUrl: nil, imageSha: nil)
        let second = HoldsDocumentProduct(id: UUID(), manufacturer: "euro holds", name: "JUG", buyUrl: nil, imageSha: nil)
        let third = HoldsDocumentProduct(id: UUID(), manufacturer: "EURO HOLDS", name: "jug", buyUrl: nil, imageSha: nil)
        let inventory = HoldInventory(
            holds: Support.document([(second, centre), (third, centre), (first, centre)]), panels: [centre])

        for sort in HoldInventorySort.allCases {
            #expect(inventory.shown(manufacturer: nil, sort: sort).map(\.product) == [second, third, first])
        }
        #expect(inventory.manufacturers == ["euro holds"])
    }

    @Test func theRouteOpensTheWebsPage() {
        let wall = UUID()

        #expect(WallRoute.holdInventory(wall).webPath == "/walls/\(WallPaths.id(wall))/inventory")
        #expect(WallRoute.holdInventory(wall).wallId == wall)
    }
}
