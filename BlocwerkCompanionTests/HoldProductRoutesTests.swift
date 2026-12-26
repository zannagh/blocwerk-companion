import Foundation
import Testing
@testable import Blocwerk

/// The products' requests, their answers, and how names are told alike.
struct HoldProductRoutesTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private static let product = #"""
        {"id":"7e000000-0000-4000-8000-000000000001","manufacturerId":"7d000000-0000-4000-8000-000000000001",
         "manufacturer":"EuroHolds","name":"Big Jug","buyUrl":null,"imageSha":null,"approval":"Approved"}
        """#

    private func client(_ status: Int = 200, _ body: String) -> (APIClient, URL) {
        let (session, base) = StubURLProtocol.session { _ in (status, Data(body.utf8)) }
        return (APIClient(baseURL: base, session: session), base)
    }

    @Test func manufacturersAndProductsAreRead() async throws {
        let (makers, makersBase) = client(200, #"[{"id":"7d000000-0000-4000-8000-000000000001","name":"EuroHolds"}]"#)
        #expect(try await makers.holdManufacturers().map(\.name) == ["EuroHolds"])
        #expect(StubURLProtocol.recorded(for: makersBase).last?.url?.path() == "/api/v1/hold-products/manufacturers")
        let (list, listBase) = client(200, "[\(Self.product)]")
        #expect(try await list.holdProducts(manufacturerId: HoldProductSamples.maker) == [HoldProductSamples.jug])
        let url = try #require(StubURLProtocol.recorded(for: listBase).last?.url)
        #expect(url.path() == "/api/v1/hold-products" && url.query() == "manufacturerId=7d000000-0000-4000-8000-000000000001")
        let (one, oneBase) = client(200, Self.product)
        #expect(try await one.holdProduct(HoldProductSamples.crimp.id) == HoldProductSamples.jug)
        #expect(StubURLProtocol.recorded(for: oneBase).last?.url?.path()
            == "/api/v1/hold-products/7e000000-0000-4000-8000-000000000002")
    }

    @Test func addingPostsBothNames() async throws {
        let (client, base) = client(200, Self.product)
        _ = try await client.addHoldProduct(wall, NewHoldProduct(manufacturer: "EuroHolds", name: "Big Jug"))
        let request = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/hold-products")
        let body = try JSONSerialization.jsonObject(with: try #require(request.httpBody)) as? [String: String]
        #expect(body == ["manufacturer": "EuroHolds", "name": "Big Jug"])
    }

    @Test(arguments: [400, 403]) func aRefusalKeepsItsWords(status: Int) async {
        let (client, _) = client(status, #"{"message":"Not that name."}"#)
        await #expect(throws: APIError.rejected(message: "Not that name.")) {
            try await client.addHoldProduct(wall, NewHoldProduct(manufacturer: "a", name: "b"))
        }
        #expect(HoldEditorText.productMessage(for: APIError.rejected(message: "Not that name.")) == "Not that name.")
    }

    @Test func anUnknownApprovalCountsAsApproved() throws {
        let json = Self.product.replacingOccurrences(of: "Approved", with: "Shelved")
        #expect(try JSONDecoder().decode(HoldProduct.self, from: Data(json.utf8)).approval == .approved)
        let waiting = Self.product.replacingOccurrences(of: "Approved", with: "Waiting")
        #expect(try JSONDecoder().decode(HoldProduct.self, from: Data(waiting.utf8)).approval == .waiting)
    }

    @Test func namesMatchByLettersAndDigits() {
        #expect(HoldProductMatch.isSame("Grün-Griff", "grun griff"))
        #expect(HoldProductMatch.isSame("E.P. Holds", "ep  holds"))
        #expect(!HoldProductMatch.isSame("Set 2", "Set 3"))
        #expect(HoldProductMatch.matches("Big Jug No. 7", typed: " jugno7 "))
        #expect(HoldProductMatch.matches("Big Jug", typed: " . "))
        #expect(!HoldProductMatch.matches("Big Jug", typed: "crimp"))
    }

    @Test func aNameIsNewWhenNoneIsItsEqual() {
        let names = ["Big Jug", "Crimp"]
        #expect(HoldProductMatch.newName(typed: " Big ", among: names) == "Big")
        #expect(HoldProductMatch.newName(typed: "big-jug", among: names) == nil)
        #expect(HoldProductMatch.newName(typed: " .- ", among: names) == nil)
        #expect(HoldProductMatch.limited(String(repeating: "a", count: 70), to: 64).count == 64)
        #expect(HoldProductMatch.limited("ab🧗", to: 3) == "ab")
    }

    @Test func theCardSaysWhatTheHoldIs() async {
        let jug = HoldProductSamples.jug
        let samples = HoldProductSamples()
        #expect(HoldEditorText.product(nil, read: nil) == "Not set")
        #expect(HoldEditorText.product(jug.id, read: nil) == "…")
        #expect(HoldEditorText.product(jug.id, read: await HoldProductRead.of(jug.id, from: samples.source))
            == "EuroHolds · Big Jug")
        samples.failure.withLock { $0 = .status(500) }
        #expect(HoldEditorText.product(jug.id, read: await HoldProductRead.of(jug.id, from: samples.source))
            == "Set, but its name could not be read.")
        #expect(HoldEditorText.note(.waiting) == "Waiting for approval: its picture and link are shown only to who added it.")
        #expect(HoldEditorText.note(.rejected) == "Rejected." && HoldEditorText.note(.approved) == nil)
    }

    @Test func theFixturesAddOnceByName() async throws {
        let source = HoldProductShelf().source
        let makers = try await source.manufacturers()
        #expect(makers.map(\.name) == ["EuroHolds", "Grüngriff"])
        let known = try await source.add(NewHoldProduct(manufacturer: "euro holds", name: "big-jug"))
        #expect(try await source.products(makers[0].id).contains(known))
        let added = try await source.add(NewHoldProduct(manufacturer: "EuroHolds", name: "Pinch"))
        #expect(added.manufacturerId == makers[0].id)
        #expect(try await source.product(added.id) == added)
    }
}
