import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A star on a gym: read from every answer, listed first, sent at once and put back when it is refused, and hidden by an
/// instance that has none.
@MainActor
struct GymStarTests {
    private let defaults = UserDefaults(suiteName: "GymStarTests-\(UUID().uuidString)")!

    private nonisolated static func id(_ number: Int) -> UUID {
        UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a00\(number)")!
    }

    /// `star` is `"isFavourite":true`, `"isFavourite":false`, or nothing at all, as an older instance answers.
    private nonisolated static func gym(_ number: Int, _ name: String, _ star: String = "") -> String {
        #"{"id":"\#(id(number))","name":"\#(name)","address":"Munich","isHidden":false\#(star.isEmpty ? "" : ",")\#(star)}"#
    }

    private nonisolated static let list = #"{"gyms":[\#(gym(1, "Arena", #""isFavourite":false"#)),"#
        + #"\#(gym(2, "Cube", #""isFavourite":true"#)),\#(gym(3, "Barn", #""isFavourite":true"#)),"#
        + #"\#(gym(4, "Dome", #""isFavourite":false"#))],"nextPage":null}"#

    private func service(_ answer: @escaping @Sendable (URLRequest) -> (Int, String)) -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = answer(request)
            return (status, Data(text.utf8))
        }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func loaded(
        favourite: @escaping @Sendable () -> (Int, String)
    ) async -> (GymListModel, APIGymService, URL) {
        let (service, base) = service { request in
            let path = request.url?.path() ?? ""
            if path.hasSuffix("/favourite") {
                return favourite()
            }
            return path.hasSuffix("/mine") ? (404, "") : (200, Self.list)
        }
        let model = GymListModel(defaults: defaults)
        await model.load(from: service)
        return (model, service, base)
    }

    @Test func isFavouriteIsReadAndAbsentIsNotStarred() throws {
        let decoder = JSONDecoder()
        let starred = try decoder.decode(Gym.self, from: Data(Self.gym(1, "Arena", #""isFavourite":true"#).utf8))
        let plain = try decoder.decode(Gym.self, from: Data(Self.gym(1, "Arena").utf8))
        let page = try decoder.decode(GymsResponse.self, from: Data(Self.list.utf8))
        #expect(starred.isStarred && starred.isFavourite == true)
        #expect(!plain.isStarred && plain.isFavourite == nil)
        #expect(page.gyms.map(\.isStarred) == [false, true, true, false])
    }

    @Test func theStarredComeFirstByNameAndTheHomeGymAboveThem() {
        let gyms = (try? JSONDecoder().decode(GymsResponse.self, from: Data(Self.list.utf8)).gyms) ?? []
        #expect(GymOrder.favourites(in: gyms, home: nil).map(\.name) == ["Barn", "Cube"])
        #expect(GymOrder.favourites(in: gyms, home: Self.id(2)).map(\.name) == ["Cube", "Barn"])
        #expect(GymOrder.others(in: gyms, home: nil).map(\.name) == ["Arena", "Dome"], "the others as they came")
        #expect(GymOrder.others(in: gyms, home: Self.id(4)).map(\.name) == ["Dome", "Arena"], "an unstarred home gym leads them")
    }

    @Test func aStarIsShownAtOnceAndSentAsAPut() async throws {
        let (model, service, base) = await loaded { (200, #"{"gymId":"x","favourite":true}"#) }
        let arena = try #require(model.gyms?.first)
        await model.toggleStar(arena, from: service)
        #expect(model.favourites(home: nil).map(\.name) == ["Arena", "Barn", "Cube"] && model.starError == nil)
        let sent = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(sent.httpMethod == "PUT" && sent.url?.path().hasSuffix("/gyms/\(Self.id(1).uuidString.lowercased())/favourite") == true)
        #expect(try JSONDecoder().decode([String: Bool].self, from: try #require(sent.httpBody)) == ["favourite": true])
        await model.toggleStar(try #require(model.gyms?.first), from: service)
        #expect(model.favourites(home: nil).map(\.name) == ["Barn", "Cube"])
    }

    @Test func aRefusalPutsTheStarBackAndSaysWhatTheInstanceSaid() async throws {
        let sentence = "A tablet cannot keep favourites."
        let (model, service, _) = await loaded { (403, #"{"message":"\#(sentence)"}"#) }
        await model.toggleStar(try #require(model.gyms?.first), from: service)
        #expect(model.starError == sentence && model.gyms?.first?.isStarred == false)
        #expect(GymRouteSupport.shared.isOffered(.favourite, by: service), "a refusal is not an older instance")
    }

    @Test func aFailureWithoutWordsPutsTheStarBackToo() async throws {
        let (model, service, _) = await loaded { (500, "") }
        await model.toggleStar(try #require(model.gyms?.last), from: service)
        #expect(model.gyms?.last?.isStarred == false && model.starError?.contains("star the gym") == true)
    }

    @Test func anOlderInstanceHidesTheStarForTheRun() async throws {
        let (model, service, base) = await loaded { (404, "") }
        #expect(GymRouteSupport.shared.isOffered(.favourite, by: service))
        await model.toggleStar(try #require(model.gyms?.first), from: service)
        #expect(!GymRouteSupport.shared.isOffered(.favourite, by: service))
        #expect(model.gyms?.first?.isStarred == false && model.starError == nil)
        // Another instance is still asked.
        let (other, _) = self.service { _ in (200, "") }
        #expect(GymRouteSupport.shared.isOffered(.favourite, by: other))
        #expect(StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "PUT" }.count == 1)
    }

    @Test func theGymsPageStarsTheGymAndHidesTheStarOnAnOlderInstance() async throws {
        let isOlder = Mutex(false)
        let (service, _) = service { request in
            let path = request.url?.path() ?? ""
            if request.httpMethod == "PUT" {
                return isOlder.withLock { $0 } ? (404, "") : (200, "{}")
            }
            return path.hasSuffix("/walls") || path.hasSuffix("/ascents") ? (200, path.hasSuffix("/walls") ? "[]" : #"{"ascents":[]}"#)
                : path.hasSuffix("/sections") ? (404, "") : (200, Self.gym(1, "Arena", #""isFavourite":false"#))
        }
        let model = GymPageModel(
            gymId: Self.id(1), service: service, log: APIActivityService(client: service.client))
        await model.load()
        #expect(model.offersStars && model.gym?.isStarred == false)
        #expect(await model.toggleStar() == nil && model.gym?.isStarred == true)
        #expect(await model.toggleStar() == nil && model.gym?.isStarred == false)
        isOlder.withLock { $0 = true }
        #expect(await model.toggleStar() == nil && model.gym?.isStarred == false && !model.offersStars)
    }
}
