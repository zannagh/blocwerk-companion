import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A gym as home instead of a wall: the profile's field, what is sent, the bar and the chooser.
@MainActor
struct HomeGymTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let wall = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000b001")!

    private nonisolated static func profile(_ home: String) -> Data {
        Data("""
        {"id":"\(wall)","name":"A","accountName":"A","role":"User","memberSince":"2025-01-01T00:00:00+00:00",
        \(home)"gradeScale":"font","notifications":{}}
        """.utf8)
    }

    private func decoded(_ home: String) throws -> MeProfile {
        try DocumentDecoder.decode(MeProfile.self, from: Self.profile(home))
    }

    private func sent(_ patch: ProfilePatch) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(patch)) as? [String: Any])
    }

    @Test func noFieldIsNotTheSameAsNoGym() throws {
        #expect(try decoded(#""homeWallId":"\#(Self.wall)","#).homeGym == .unsupported)
        #expect(try decoded(#""homeWallId":null,"homeGymId":null,"#).homeGym == ProfileHomeGym.none)
        let home = try decoded(#""homeWallId":null,"homeGymId":"\#(Self.gym)","#)
        #expect(home.homePlace == .gym(Self.gym))
        for profile in [home, try decoded(#""homeWallId":"\#(Self.wall)","#)] {
            #expect(try JSONDecoder().decode(MeProfile.self, from: JSONEncoder().encode(profile)) == profile)
        }
    }

    @Test func oneHomeClearsTheOther() throws {
        let gym = try decoded(#""homeWallId":null,"homeGymId":"\#(Self.gym)","#)
        let wall = gym.applying(.home(.wall(Self.wall), instead: gym.homePlace))
        #expect(wall.homePlace == .wall(Self.wall) && wall.homeGym == ProfileHomeGym.none)
        #expect(wall.applying(.home(.gym(Self.gym), instead: wall.homePlace)) == gym)
        #expect(gym.applying(.home(nil, instead: gym.homePlace)).homePlace == nil)
        let old = try decoded(#""homeWallId":null,"#)
        #expect(old.applying(.home(.wall(Self.wall), instead: nil)).homeGym == .unsupported)
    }

    @Test func onlyOneOfTheTwoFieldsIsSent() throws {
        let gym = try sent(.home(.gym(Self.gym), instead: .wall(Self.wall)))
        #expect(gym["homeGymId"] as? String == Self.gym.uuidString && gym.count == 1)
        #expect(try sent(.home(.wall(Self.wall), instead: .gym(Self.gym))).keys.sorted() == ["homeWallId"])
        let none = try sent(.home(nil, instead: .gym(Self.gym)))
        #expect(none["homeGymId"] is NSNull && none.count == 1)
        #expect(try sent(.home(nil, instead: .wall(Self.wall))).keys.sorted() == ["homeWallId"])
    }

    @Test func theBarKnowsOneHome() {
        let bar = TabBarState()
        bar.apply(home: .some(nil), gym: Self.gym, session: nil)
        #expect(bar.homePlace == .gym(Self.gym) && bar.home == .some(nil))
        bar.apply(home: UUID??.none, session: nil)
        #expect(bar.homePlace == .gym(Self.gym), "a failed read keeps it")
        bar.homeSaved(Self.wall)
        #expect(bar.homePlace == .wall(Self.wall) && bar.homeGymId == nil)
        bar.homeSaved(nil, gym: Self.gym)
        bar.reset()
        #expect(bar.homePlace == nil && !bar.takesHomeGym)
    }

    /// The instance with or without the gym's field; the second page of gyms fails when it is asked for the first time.
    private func model(_ home: String, saved: String = "") -> (ChooseHomeModel, URL) {
        let hasFailed = Mutex(false)
        let (session, base) = StubURLProtocol.session { request in
            switch (request.url?.path() ?? "", request.httpMethod) {
            case (APIProfileService.path, "PATCH"): return (saved.isEmpty ? 400 : 200, Self.profile(saved))
            case (APIProfileService.path, _): return (200, Self.profile(home))
            case (WallPaths.meWalls, _): return (200, Data("[]".utf8))
            case (GymPaths.gyms, _):
                let isSecond = request.url?.query()?.contains("page=1") == true
                if isSecond, !hasFailed.withLock({ let had = $0; $0 = true; return had }) {
                    return (503, Data())
                }
                let row = isSecond ? #"{"id":"\#(Self.wall)","name":"Zinnen","address":"B","isHidden":false}"# : #"{"id":"\#(Self.gym)","name":"Alm","address":"A","isHidden":false}"#
                return (200, Data(#"{"gyms":[\#(row)],"nextPage":\#(isSecond ? "null" : "1")}"#.utf8))
            default: return (404, Data())
            }
        }
        let client = APIClient(baseURL: base, session: session)
        return (ChooseHomeModel(service: APIProfileService(client: client), publicWalls: nil, gyms: APIGymService(client: client)), base)
    }

    @Test func gymsAreOfferedOnlyWhereOneCanBeHome() async {
        let (old, _) = model(#""homeWallId":null,"#)
        _ = await old.start(TabBarState())
        #expect(old.mine == .loaded([]) && old.gyms.isEmpty && old.nextGyms == nil)

        let (model, _) = model(#""homeWallId":null,"homeGymId":null,"#)
        #expect(await model.start(TabBarState()) == nil)
        #expect(model.gyms.map(\.name) == ["Alm"] && model.nextGyms == 1)
        await model.loadMoreGyms()
        #expect(model.gymsFailed && model.nextGyms == 1)
        await model.loadMoreGyms()
        #expect(model.gyms.map(\.name) == ["Alm", "Zinnen"] && model.nextGyms == nil && !model.gymsFailed)
    }

    @Test func aHomeGymOpensInsteadOfAsking() async {
        let (model, _) = model(#""homeWallId":null,"homeGymId":"\#(Self.gym)","#)
        let bar = TabBarState()
        #expect(await model.start(bar) == .gym(Self.gym))
        #expect(bar.homePlace == .gym(Self.gym) && bar.takesHomeGym)
    }

    @Test func aChosenGymIsSavedOrTheRefusalSaid() async {
        let none = #""homeWallId":null,"homeGymId":null,"#
        let (model, _) = model(none, saved: #""homeWallId":null,"homeGymId":"\#(Self.gym)","#)
        let bar = TabBarState()
        _ = await model.start(bar)
        await model.choose(.gym(Self.gym), bar: bar)
        #expect(bar.homePlace == .gym(Self.gym) && model.saves == 1)

        let (refused, _) = self.model(none)
        let other = TabBarState()
        _ = await refused.start(other)
        await refused.choose(.gym(Self.gym), bar: other)
        #expect(refused.saveError == "Your home gym was not saved. Please try again." && refused.saves == 0 && other.homePlace == nil)
    }
}
