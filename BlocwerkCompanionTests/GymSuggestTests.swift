import Foundation
import Testing
@testable import Blocwerk

/// "Suggest a gym": the similar gyms first, the words of a refusal, and no suggestion sent twice by a guess.
@MainActor
struct GymSuggestTests {
    private nonisolated static let suggestion = """
        {"requests":[{"id":"6b1b0c2e-1111-4a6f-9c11-00000000e001","name":"Blockhaus","address":"Freiburg","website":null,
        "relation":"Climber","reason":"We climb there.","status":"Pending","createdAt":"2026-12-01T10:00:00.5+00:00",
        "answer":null,"gymId":null}]}
        """

    /// Searches find nothing; a change is answered by `change`.
    private func model(change: Int, message: String = "") -> (GymSuggestModel, URL) {
        let (session, base) = StubURLProtocol.session { request in
            if request.url!.path().hasSuffix("/search") {
                return (200, Data("[]".utf8))
            }
            if request.httpMethod != "GET" {
                return (change, Data(message.utf8))
            }
            return (200, Data(Self.suggestion.utf8))
        }
        let model = GymSuggestModel(service: APIGymService(client: APIClient(baseURL: base, session: session)))
        (model.name, model.town, model.reason) = ("Blockhaus", "Freiburg", "We climb there.")
        return (model, base)
    }

    private func sent(to base: URL) -> [URLRequest] {
        StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }
    }

    @Test func nothingIsSentBeforeTheSimilarGymsWereAskedFor() async {
        let (model, base) = model(change: 201)
        await model.send()
        #expect(sent(to: base).isEmpty)
        await model.check()
        #expect(model.similar == [])
        await model.send()
        #expect(sent(to: base).count == 1)
        #expect(model.name.isEmpty && model.reason.isEmpty && model.similar == nil)
        #expect(model.suggestions.first?.statusWords == "Waiting for an answer")
    }

    @Test func theAddressIsTheStreetAndTheTown() async {
        let (model, base) = model(change: 201)
        model.street = " Musterstr. 1 "
        model.relation = .operator
        await model.check()
        await model.send()
        let body = sent(to: base).first?.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: String] }
        #expect(body?["address"] == "Musterstr. 1, Freiburg")
        #expect(body?["relation"] == "Operator")
    }

    @Test func aChangedTownAsksAgain() async {
        let (model, _) = model(change: 201)
        await model.check()
        model.changed()
        #expect(model.similar == nil)
    }

    @Test func aRefusalKeepsWhatWasTypedAndSaysWhy() async {
        let (model, _) = model(change: 400, message: #"{"message":"You can suggest at most 3 gyms a day."}"#)
        await model.check()
        await model.send()
        #expect(model.error == "You can suggest at most 3 gyms a day.")
        #expect(model.name == "Blockhaus" && model.said == nil)
    }

    @Test func aLostAnswerShowsWhatStands() async {
        let (model, _) = model(change: 502)
        await model.check()
        await model.send()
        #expect(model.error == GymSuggestModel.readAgain && model.said == nil)
        #expect(model.suggestions.count == 1)
    }

    @Test func oneIsTakenBack() async {
        let (model, base) = model(change: 204)
        await model.load()
        await model.takeBack(model.suggestions[0].id)
        let delete = StubURLProtocol.recorded(for: base).first { $0.httpMethod == "DELETE" }
        #expect(delete?.url?.path() == "/api/v1/gyms/requests/6b1b0c2e-1111-4a6f-9c11-00000000e001")
        #expect(model.said == "Taken back.")
    }
}
