import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// Finding a gym: the pages by name, the search, and an instance without gyms.
@MainActor
struct GymListTests {
    private let defaults = UserDefaults(suiteName: "GymListTests-\(UUID().uuidString)")!

    private nonisolated static func gym(_ number: Int, _ name: String) -> String {
        #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000a00\#(number)","name":"\#(name)","kind":"Gym","address":"Munich","latitude":null,"longitude":null,"externalGymId":null,"isHidden":false,"isOwner":false,"myRole":null,"syncedFromTopLogger":false}"#
    }

    private func service(_ answers: @escaping @Sendable (URL) -> (Int, String)) -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = answers(request.url!)
            return (status, Data(text.utf8))
        }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }

    @Test func thePagesComeOneByOneWithoutDoubles() async {
        let (service, _) = service { url in
            url.query()?.contains("page=1") == true
                ? (200, #"{"gyms":[\#(Self.gym(2, "Blockhaus")),\#(Self.gym(3, "Cube"))],"nextPage":null}"#)
                : (200, #"{"gyms":[\#(Self.gym(1, "Arena")),\#(Self.gym(2, "Blockhaus"))],"nextPage":1}"#)
        }
        let model = GymListModel(defaults: defaults)
        await model.load(from: service)
        #expect(model.isOffered && model.nextPage == 1)
        await model.more(from: service)
        #expect(model.gyms?.map(\.name) == ["Arena", "Blockhaus", "Cube"] && model.nextPage == nil)
    }

    @Test func anInstanceWithoutGymsOffersNone() async {
        let (service, _) = service { _ in (404, "") }
        let model = GymListModel(defaults: defaults)
        await model.load(from: service)
        #expect(!model.isOffered && model.error == nil)
    }

    @Test func gymsSeenOnceStayOfferedWithoutAConnection() async {
        let isDown = Mutex(false)
        let (service, _) = service { _ in isDown.withLock { $0 } ? (503, "") : (200, #"{"gyms":[],"nextPage":null}"#) }
        await GymListModel(defaults: defaults).load(from: service)
        isDown.withLock { $0 = true }
        let model = GymListModel(defaults: defaults)
        await model.load(from: service)
        #expect(model.isOffered && model.error != nil && model.gyms == nil)
        // Signed out, there is nothing to ask.
        await model.load(from: nil)
        #expect(!model.isOffered && model.error == nil)
    }

    @Test func aNameIsSearchedAndATownAloneIsNot() async {
        let (service, base) = service { url in
            url.path().hasSuffix("/search") ? (200, "[\(Self.gym(1, "Block & Bar"))]") : (200, #"{"gyms":[],"nextPage":3}"#)
        }
        let model = GymListModel(defaults: defaults)
        model.town = "Köln"
        await model.load(from: service)
        #expect(model.hasTownAlone && model.gyms?.isEmpty == true)
        model.name = " Block & B "
        await model.load(from: service)
        #expect(model.gyms?.count == 1 && model.nextPage == nil && !model.hasTownAlone)
        let asked = StubURLProtocol.recorded(for: base).last?.url
        let items = asked.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }?.queryItems
        #expect(items == [URLQueryItem(name: "name", value: "Block & B"), URLQueryItem(name: "town", value: "Köln")])
    }

    /// Arena and Cube on the list; `mine` answers for the own gyms, a match is Cube.
    private func ownService(_ mine: @escaping @Sendable () -> (Int, String)) -> APIGymService {
        service { url in
            if url.path().hasSuffix("/gyms/mine") {
                return mine()
            }
            if url.path().hasSuffix("/search") {
                return (200, "[\(Self.gym(3, "Cube"))]")
            }
            return (200, #"{"gyms":[\#(Self.gym(1, "Arena")),\#(Self.gym(3, "Cube"))],"nextPage":null}"#)
        }.0
    }

    private nonisolated static var cubeAndAHiddenOne: (Int, String) {
        let hidden = gym(4, "Depot").replacingOccurrences(of: #""isHidden":false"#, with: #""isHidden":true"#)
        return (200, #"{"gyms":[\#(gym(3, "Cube")),\#(hidden)]}"#)
    }

    @Test func ownGymsStandApartAndAreNotListedTwice() async {
        let model = GymListModel(defaults: defaults)
        await model.load(from: ownService { Self.cubeAndAHiddenOne })
        #expect(model.ownShown.map(\.name) == ["Cube", "Depot"] && model.ownShown.last?.isHidden == true)
        #expect(model.listed?.map(\.name) == ["Arena"])
    }

    @Test func withoutTheRouteTheListIsAsItWas() async {
        let model = GymListModel(defaults: defaults)
        await model.load(from: ownService { (404, "") })
        #expect(model.ownShown.isEmpty && model.error == nil)
        #expect(model.listed?.map(\.name) == ["Arena", "Cube"])
    }

    @Test func failedOwnGymsNeverFailTheList() async {
        let model = GymListModel(defaults: defaults)
        await model.load(from: ownService { (500, "") })
        #expect(model.ownShown.isEmpty && model.error == nil && model.isOffered)
        #expect(model.listed?.map(\.name) == ["Arena", "Cube"])
    }

    @Test func aFailedReadKeepsTheOwnGymsThatWereThere() async {
        let isDown = Mutex(false)
        let service = ownService { isDown.withLock { $0 } ? (500, "") : Self.cubeAndAHiddenOne }
        let model = GymListModel(defaults: defaults)
        await model.load(from: service)
        isDown.withLock { $0 = true }
        await model.load(from: service)
        #expect(model.ownShown.map(\.name) == ["Cube", "Depot"])
    }

    @Test func ownGymsStayWhenTheListCannotBeRead() async {
        let (service, _) = service { url in url.path().hasSuffix("/gyms/mine") ? Self.cubeAndAHiddenOne : (503, "") }
        let model = GymListModel(defaults: defaults)
        await model.load(from: service)
        #expect(model.ownShown.count == 2 && model.listed == nil && model.error != nil)
    }

    @Test func aSearchShowsEveryMatchAndNoOwnGymsApart() async {
        let service = ownService { Self.cubeAndAHiddenOne }
        let model = GymListModel(defaults: defaults)
        await model.load(from: service)
        model.name = "cu"
        await model.load(from: service)
        #expect(model.ownShown.isEmpty)
        #expect(model.listed?.map(\.name) == ["Cube"])
    }

    @Test func signingOutForgetsTheOwnGyms() async {
        let model = GymListModel(defaults: defaults)
        await model.load(from: ownService { Self.cubeAndAHiddenOne })
        await model.load(from: nil)
        #expect(model.own.isEmpty)
    }

    /// Signed in as somebody else, with no read in between: the first account's gyms are gone, also when the read fails.
    @Test func anotherAccountNeverSeesTheOwnGymsOfTheOneBefore() async {
        let isDown = Mutex(false)
        let service = ownService { isDown.withLock { $0 } ? (500, "") : Self.cubeAndAHiddenOne }
        let model = GymListModel(defaults: defaults)
        await model.load(from: service, owner: "a")
        #expect(model.own.count == 2)
        isDown.withLock { $0 = true }
        await model.load(from: service, owner: "b")
        #expect(model.own.isEmpty && model.listed?.map(\.name) == ["Arena", "Cube"])
    }

    @Test func aWallOpensAsTheReaderMay() {
        let wall = UUID()
        #expect(GymWallWay(to: wall, own: [wall], role: nil, readsPublicWalls: true) == .member)
        #expect(GymWallWay(to: wall, own: [], role: "Moderator", readsPublicWalls: true) == .member)
        #expect(GymWallWay(to: wall, own: [], role: nil, readsPublicWalls: true) == .visitor)
        #expect(GymWallWay(to: wall, own: [], role: nil, readsPublicWalls: false) == .web)
    }
}
