import Foundation
import Testing
@testable import Blocwerk

/// What a product says about mounting, its set and prices, what an older instance leaves out, and the wall's picture.
struct HoldProductFactsTests {
    private let product = UUID()
    private let wall = UUID()
    private let first = UUID()
    private let second = UUID()

    private var set: [HoldProductSetHold] {
        [HoldProductSetHold(id: first, name: "1/2"), HoldProductSetHold(id: second, name: "2/2")]
    }

    private func source(
        _ answers: @escaping @Sendable (URLRequest) -> (Int, Data)
    ) -> (HTTPWallDataSource, APIClient, URL) {
        let (session, base) = StubURLProtocol.session(answers)
        let client = APIClient(baseURL: base, session: session)
        return (HTTPWallDataSource(client: client), client, base)
    }

    @Test func theNewFieldsAreReadAndAnOlderInstancesProductHasNone() throws {
        let new = try DocumentDecoder.decode(HoldsDocumentProduct.self, from: Data(#"""
        {"id":"\#(product)","manufacturer":"m","name":"n","buyUrl":null,"imageSha":"aa","mounts":["Screw","Bolt"],
        "set":[{"id":"\#(first)","name":"1/2"}],"prices":[{"region":"Eu","amount":89,"currency":"EUR"}],
        "wallImageSha":"bb"}
        """#.utf8))
        #expect(new.set?.first?.name == "1/2" && new.prices?.first?.amount == 89 && new.shownImageSha == "bb")
        let old = try DocumentDecoder.decode(HoldsDocumentProduct.self, from: Data(#"""
        {"id":"\#(product)","manufacturer":"m","name":"n","buyUrl":null,"imageSha":"aa"}
        """#.utf8))
        #expect(old.mounts == nil && old.set == nil && old.prices == nil && old.shownImageSha == "aa")
        #expect(HoldProductText.mounts(old.mounts) == nil && HoldProductText.set(old.set, holds: [first]) == nil)
        #expect(HoldProductText.prices(old.prices, region: .eu).picked == nil)
        #expect(HoldProductText.prices(old.prices, region: .eu).others.isEmpty)
    }

    @Test func theWordsAreTheWebsites() {
        #expect(HoldProductText.mounts(["Bolt", "Screw"]) == "Screws or bolt")
        #expect(HoldProductText.mounts(["Bolt"]) == "Bolt")
        #expect(HoldProductText.set(set, holds: [second]) == "Set of 2 · 2/2")
        #expect(HoldProductText.onWall(set, holds: [first]) == "1 of 2 on this wall\nMissing: 2/2")
        #expect(HoldProductText.onWall(set, holds: [first, second]) == "2 of 2 on this wall")
        let price = HoldProductPrice(region: "Usa", amount: 94.5, currency: "USD")
        #expect(HoldProductText.price(price, isSet: true) == "94.50 USD for the whole set · USA")
        #expect(HoldProductText.price(price, isSet: false) == "94.50 USD · USA")
    }

    @Test(arguments: [("de_CH", HoldPriceRegion.switzerland), ("en_GB", .unitedKingdom), ("en_US", .usa),
                      ("de_DE", .eu), ("ja_JP", .eu)])
    func thePhonesRegionPicksThePrice(locale: String, region: HoldPriceRegion) {
        #expect(HoldPriceRegion.of(Locale(identifier: locale)) == region)
        let prices = [HoldProductPrice(region: "Usa", amount: 1, currency: "USD"),
                      HoldProductPrice(region: "Eu", amount: 2, currency: "EUR")]
        let split = HoldProductText.prices(prices, region: region)
        #expect(split.picked?.region == (region == .usa ? "Usa" : region == .eu ? "Eu" : nil))
        #expect(split.others.count + (split.picked == nil ? 0 : 1) == 2)
    }

    @Test func aBouldersAndTheInventorysRowsNameTheHoldsOfTheSet() throws {
        let holds = try DocumentDecoder.decode(HoldsDocument.self, from: Data(#"""
        {"v":1,"wallId":"\#(wall)","generation":1,"products":[{"id":"\#(product)","manufacturer":"m","name":"n",
        "buyUrl":null,"imageSha":null}],"holds":[{"id":"\#(first)","panelId":null,"generation":1,"x":0,"y":0,
        "radius":0.1,"color":null,"category":"Hand","handType":null,"onKickboard":false,"virtual":false,"kept":false,
        "stackedOn":null,"shape":null,"control":null,"holes":null,"product":"\#(product)","setMember":"\#(second)",
        "mount":["Bolt"]}]}
        """#.utf8))
        #expect(HoldProductRow.rows(holdIds: [first], holds: holds).first?.setHolds == [second])
        #expect(HoldInventory(holds: holds, panels: nil).groups.first?.setHolds == [second])
    }

    @Test func theWallsOwnPictureHasItsOwnAddress() async throws {
        let (source, _, base) = source { _ in (404, Data()) }
        let own = HoldsDocumentProduct(
            id: product, manufacturer: "m", name: "n", buyUrl: nil, imageSha: "aa", wallImageSha: "bb")
        _ = await HoldProductImages().image(own, wallId: wall, source: source)
        let asked = try #require(StubURLProtocol.recorded(for: base).first?.url)
        #expect(asked.query() == "wall=\(WallPaths.id(wall))&v=bb")
    }

    @Test func anOlderInstanceShowsNoOwnVersionAndAnswersTheEditorAsShared() async throws {
        let shared = #"""
        {"id":"\#(product)","manufacturerId":"\#(wall)","manufacturer":"m","name":"n","buyUrl":null,
        "imageSha":null,"approval":"Approved"}
        """#
        let (source, client, _) = source { request in
            request.url?.path().contains("/walls/") == true ? (404, Data()) : (200, Data(shared.utf8))
        }
        #expect(await source.showsOwnVersion(of: product, wallId: wall) == false)
        let read = try await client.holdProduct(product, wallId: wall)
        #expect(read.name == "n" && read.prices == nil && read.changedForWall == nil)
    }
}
