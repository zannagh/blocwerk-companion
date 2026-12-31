import Foundation
import Testing
@testable import Blocwerk

/// "Add a gym" against a stub instance.
@MainActor
struct GymAddTests {
    private nonisolated static let gymId = "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10"

    private func model(add: @escaping @Sendable () -> (Int, Data)) -> (GymAddModel, URL) {
        let (session, base) = StubURLProtocol.session(headers: [:]) { request in
            request.httpMethod == "POST" ? add() : (200, Data("[]".utf8))
        }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session)
        let model = GymAddModel(service: APIGymService(client: client))
        (model.name, model.street, model.town) = (" Blockhaus ", "Weg 1", "Freiburg")
        return (model, base)
    }

    private func sent(_ base: URL) throws -> [[String: Any]] {
        try StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }.map {
            try #require(try JSONSerialization.jsonObject(with: $0.httpBody ?? Data()) as? [String: Any])
        }
    }

    @Test func theGymIsLookedForFirstAndThenAdded() async throws {
        let (model, base) = model { (201, Data(#"{"id":"\#(Self.gymId)"}"#.utf8)) }
        #expect(await model.add() == nil)
        await model.check()
        #expect(model.buttonWords == "Add the gym")
        let id = await model.add()
        #expect(id == UUID(uuidString: Self.gymId))
        let body = try #require(try sent(base).first)
        #expect(body["name"] as? String == "Blockhaus" && body["address"] as? String == "Weg 1, Freiburg")
        #expect(body["addAnyway"] as? Bool == false)
    }

    @Test func aListedGymOffersToAddItAnyway() async throws {
        let (model, base) = model { (409, Data(#"{"message":"Listed already."}"#.utf8)) }
        await model.check()
        _ = await model.add()
        #expect(model.error == "Listed already." && model.buttonWords == "Add anyway")
        _ = await model.add()
        #expect(try sent(base).last?["addAnyway"] as? Bool == true)
    }

    @Test func atTheLimitOnlySuggestingIsLeft() async {
        let (model, _) = model { (403, Data(#"{"message":"Suggest this one instead."}"#.utf8)) }
        await model.check()
        _ = await model.add()
        #expect(model.mayNotAdd && model.error == "Suggest this one instead.")
    }

    @Test func aLostAnswerAsksToLookAgain() async {
        let (model, _) = model { (502, Data()) }
        await model.check()
        _ = await model.add()
        #expect(model.error == GymAddModel.unknown && model.similar == nil)
    }
}
