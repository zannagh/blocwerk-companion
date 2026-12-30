import CoreGraphics
import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The filter left on a gym's map: read when the page opens, kept when it changes, said when part of it is gone, and kept on
/// this iPhone for an instance without the routes.
@MainActor
struct GymKeptFilterTests {
    private typealias Samples = GymMapSamples

    private let defaults = UserDefaults(suiteName: "GymKeptFilterTests-\(UUID().uuidString)")!

    /// `kept` answers the map-filter route; the map itself is the samples'.
    private func model(
        defaults custom: UserDefaults? = nil, saveDelay: Duration = .milliseconds(20), kept: @escaping @Sendable (URLRequest) -> (Int, String)
    ) -> (GymMapModel, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = request.url?.path().hasSuffix("/map-filter") == true ? kept(request) : (200, Samples.json)
            return (status, Data(text.utf8))
        }
        let service = APIGymService(client: APIClient(baseURL: base, session: session))
        let model = GymMapModel(gymId: Samples.gym, service: service, defaults: custom ?? defaults, saveDelay: saveDelay)
        model.sections = Samples.sections
        return (model, base)
    }

    private func open(_ model: GymMapModel) async {
        await model.loadFilter()
        await model.load()
        model.resize(CGSize(width: 400, height: 600))
    }

    private func asked(_ base: URL, _ method: String) -> [URLRequest] {
        StubURLProtocol.recorded(for: base).filter { $0.url?.path().hasSuffix("/map-filter") == true && $0.httpMethod == method }
    }

    @Test func theMemoryReadsWithOrWithoutItsKeys() throws {
        let full = try JSONDecoder().decode(GymFilterMemory.self, from: Data(#"{"colors":["red"],"from":"6A","to":null,"like":"dynamic"}"#.utf8))
        #expect(full == GymFilterMemory(colors: ["red"], from: "6A", like: "dynamic"))
        let bare = try JSONDecoder().decode(GymFilterMemory.self, from: Data("{}".utf8))
        #expect(bare.isEmpty)
        let filter = GymMapFilter(full)
        #expect(filter.colors == ["red"] && filter.from == "6A" && filter.like?.name == "Dynamic" && filter.memory == full)
    }

    @Test func theFilterIsReadWhenThePageOpensAndPutOnTheMap() async {
        let (model, base) = model { _ in (200, #"{"colors":["red"],"from":null,"to":"7A","like":null}"#) }
        await open(model)
        #expect(model.filter.colors == ["red"] && model.filter.to == "7A" && model.goneWords == nil)
        #expect(model.matching == 1, "only the red boulder up to 7A is left")
        await model.loadFilter()
        #expect(asked(base, "GET").count == 1, "read once")
        await model.finishSaving()
        #expect(asked(base, "PUT").isEmpty, "applying what was read keeps nothing")
    }

    @Test func theChoiceChangedWithTheMapOpenReadsTheFilterKeptForIt() async {
        let (model, base) = model { request in
            let levels = request.url?.query() == "levels=true"
            return (200, levels ? #"{"colors":["red"]}"# : #"{"colors":["red"],"to":"7A"}"#)
        }
        await open(model)
        #expect(model.filter.to == nil)
        // As the profile's read remembers it, which the service goes by.
        let key = "gymGrades.\(WallCaches.partition(for: base))"
        defer { UserDefaults.standard.removeObject(forKey: key) }
        UserDefaults.standard.set(true, forKey: key)
        model.seesLevels = false
        await model.rereading?.value
        #expect(model.filter.colors == ["red"] && model.filter.to == "7A")
        #expect(asked(base, "GET").last?.url?.query() == nil)
        UserDefaults.standard.set(false, forKey: key)
        model.seesLevels = true
        await model.rereading?.value
        #expect(model.filter.to == nil && asked(base, "GET").last?.url?.query() == "levels=true")
        #expect(asked(base, "PUT").isEmpty, "a change of the choice keeps nothing")
    }

    @Test func nothingKeptLeavesTheMapAsItIs() async {
        let (model, base) = model { _ in (204, "") }
        await open(model)
        #expect(!model.filter.isSet && model.goneWords == nil && asked(base, "GET").count == 1)
    }

    @Test func aFilterReadBeforeTheMapWaitsForTheBouldersItNarrows() async {
        let (model, _) = model { _ in (200, #"{"colors":["blue"]}"#) }
        await model.loadFilter()
        #expect(!model.filter.isSet, "no boulders yet: it would be let go of")
        await model.load()
        #expect(model.filter.colors == ["blue"])
    }

    @Test func aChangeIsKeptOnceWhenThePickingRests() async throws {
        let (model, base) = model { _ in (204, "") }
        await open(model)
        var filter = GymMapFilter()
        filter.toggle("red")
        model.narrow(filter)
        filter.toggle("blue")
        model.narrow(filter)
        await model.finishSaving()
        let puts = asked(base, "PUT")
        #expect(puts.count == 1, "one for the picking, not one for each tap")
        let sent = try JSONDecoder().decode(GymFilterMemory.self, from: try #require(puts.first?.httpBody))
        #expect(sent == GymFilterMemory(colors: ["red", "blue"]))
    }

    @Test func clearingForgetsIt() async {
        let (model, base) = model { request in request.httpMethod == "GET" ? (200, #"{"colors":["red"]}"#) : (204, "") }
        await open(model)
        model.narrow(GymMapFilter())
        await model.finishSaving()
        #expect(asked(base, "DELETE").count == 1 && asked(base, "PUT").isEmpty && !model.filter.isSet)
    }

    @Test func aColourOrGradeThatIsGoneIsLeftOutAndSaid() async {
        let (model, _) = model { _ in (200, #"{"colors":["red","pink"],"from":null,"to":"9B","like":null}"#) }
        await open(model)
        #expect(model.filter.colors == ["red"] && model.filter.to == nil)
        #expect(model.goneWords?.contains("9B") == true && model.goneWords?.contains("Pink") == true)
        model.narrow(GymMapFilter())
        #expect(model.goneWords == nil, "Clear filter takes the line away")
    }

    @Test func aFilterWhoseEverythingIsGoneIsSaidToo() async {
        let (model, _) = model { _ in (200, #"{"colors":["pink"]}"#) }
        await open(model)
        #expect(!model.filter.isSet && model.goneWords != nil && model.matching > 0, "the map is not left empty")
    }

    @Test func anOlderInstanceKeepsTheFilterOnThisIPhonePerGym() async {
        let (first, base) = model { _ in (404, "") }
        await open(first)
        #expect(!first.filter.isSet)
        var filter = GymMapFilter()
        filter.toggle("blue")
        first.narrow(filter)
        await first.finishSaving()
        #expect(asked(base, "PUT").isEmpty && asked(base, "GET").count == 1, "asked once, then remembered for the run")
        // The page is opened again: the same service, the same iPhone.
        let (again, _) = model { _ in (404, "") }
        await open(again)
        #expect(again.filter.colors == ["blue"])
        // Another gym has its own.
        let other = GymMapModel(gymId: Samples.id("a002"), service: APIGymService(client: APIClient(baseURL: base)), defaults: defaults)
        await other.loadFilter()
        #expect(!other.filter.isSet)
        again.narrow(GymMapFilter())
        await again.finishSaving()
        let (cleared, _) = model { _ in (404, "") }
        await open(cleared)
        #expect(!cleared.filter.isSet, "clearing forgets it here too")
    }

    @Test func aWordedNotFoundIsARefusalForThatGymNotAMissingRoute() async {
        let other = Samples.id("a002")
        let (session, base) = StubURLProtocol.session { request in
            let path = request.url?.path() ?? ""
            if path.contains(Samples.gym.uuidString.lowercased()), path.hasSuffix("/map-filter") {
                return (404, Data(#"{"message":"Gym not found."}"#.utf8))
            }
            return (200, Data(#"{"colors":["red"]}"#.utf8))
        }
        let service = APIGymService(client: APIClient(baseURL: base, session: session))
        let gone = GymMapModel(gymId: Samples.gym, service: service, defaults: defaults)
        await gone.loadFilter()
        #expect(!gone.filter.isSet && GymRouteSupport.shared.isOffered(.mapFilter, by: service))
        let next = GymFilterKeeper(gymId: other, service: service, defaults: defaults)
        #expect(await next.read() == GymFilterMemory(colors: ["red"]), "another gym still reads from the instance")
        await GymFilterKeeper(gymId: Samples.gym, service: service, defaults: defaults).keep(GymFilterMemory(colors: ["blue"]))
        #expect(defaults.dictionaryRepresentation().keys.allSatisfy { !$0.hasPrefix("gymMapFilter.") }, "nothing falls back to this iPhone")
        #expect(GymRouteSupport.shared.isOffered(.mapFilter, by: service))
    }

    @Test func aFilterPickedJustBeforeLeavingIsKeptAtOnce() async throws {
        let (model, base) = model(saveDelay: .seconds(30)) { _ in (204, "") }
        await open(model)
        var filter = GymMapFilter()
        filter.toggle("red")
        model.narrow(filter)
        await model.flushFilter()
        let puts = asked(base, "PUT")
        #expect(puts.count == 1)
        let sent = try JSONDecoder().decode(GymFilterMemory.self, from: try #require(puts.first?.httpBody))
        #expect(sent == GymFilterMemory(colors: ["red"]))
        await model.finishSaving()
        await model.flushFilter()
        #expect(asked(base, "PUT").count == 1, "kept once, not again")
    }

    @Test func theValueKeptIsTheOneWhenItWasPicked() async {
        let (model, base) = model(saveDelay: .milliseconds(50)) { _ in (204, "") }
        await open(model)
        var filter = GymMapFilter()
        filter.toggle("red")
        model.narrow(filter)
        await model.flushFilter()
        filter.toggle("blue")
        model.narrow(filter)
        await model.flushFilter()
        #expect(asked(base, "PUT").count == 2)
    }

    @Test func aFailedReadSaysNothingAndLeavesTheMapUnfiltered() async {
        let (model, _) = model { _ in (500, "") }
        await open(model)
        #expect(!model.filter.isSet && model.goneWords == nil)
    }
}
