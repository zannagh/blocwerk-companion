import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct ChooseHomeTests {
    private let own = UUID()
    private let open = UUID()

    /// The instance: a profile with `home`, one own wall, and a public list of it and another on the first page.
    private func model(home: UUID? = nil, profileStatus: Int = 200, saveStatus: Int = 200) -> (ChooseHomeModel, URL) {
        let (own, open) = (own, open)
        let (session, base) = StubURLProtocol.session { request in
            switch (request.url?.path() ?? "", request.httpMethod) {
            case (APIProfileService.path, "PATCH"):
                return (saveStatus, Self.profile(Self.sent(in: request)))
            case (APIProfileService.path, _):
                return (profileStatus, Self.profile(home))
            case (WallPaths.meWalls, _):
                return (200, Data(#"[{"id":"\#(own)","name":"Own","memberCount":1,"hasPhoto":false}]"#.utf8))
            case (PublicWallsAPI.path, _):
                let second = request.url?.query() == "page=1"
                let walls = second ? #"{"id":"\#(UUID())","name":"Later"}"#
                    : #"{"id":"\#(own)","name":"Own"},{"id":"\#(open)","name":"Open"}"#
                return (200, Data(#"{"walls":[\#(walls)],"nextPage":\#(second ? "null" : "1")}"#.utf8))
            default:
                return (404, Data())
            }
        }
        let service = APIProfileService(client: APIClient(baseURL: base, session: session))
        let publicWalls = PublicWallsAPI(instance: PublicWallsAPI.origin, origin: base, session: session)
        return (ChooseHomeModel(service: service, publicWalls: publicWalls), base)
    }

    private nonisolated static func sent(in request: URLRequest) -> UUID? {
        let body = request.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        return (body?["homeWallId"] as? String).flatMap(UUID.init(uuidString:))
    }

    private nonisolated static func profile(_ home: UUID?) -> Data {
        let wall = home.map { "\"\($0)\"" } ?? "null"
        return Data("""
        {"id":"\(UUID())","name":"A","accountName":"A","role":"User","memberSince":"2025-01-01T00:00:00+00:00",
        "homeWallId":\(wall),"gradeScale":"font","notifications":{}}
        """.utf8)
    }

    /// A profile read during which the bar learns something else.
    private func start(status: Int, meanwhile: UUID?) async -> (ChooseHomeModel, TabBarState, HomePlace?) {
        let bar = TabBarState()
        let (session, base) = StubURLProtocol.session { request in
            guard request.url?.path() == APIProfileService.path else {
                return (404, Data())
            }
            DispatchQueue.main.sync { MainActor.assumeIsolated { bar.homeSaved(meanwhile) } }
            return (status, Self.profile(UUID()))
        }
        let service = APIProfileService(client: APIClient(baseURL: base, session: session))
        let model = ChooseHomeModel(service: service, publicWalls: nil)
        return (model, bar, await model.start(bar))
    }

    @Test func aLateAnswerDoesNotWriteOverAHomeWallSetMeanwhile() async {
        let (_, bar, opened) = await start(status: 200, meanwhile: own)
        #expect(opened == .wall(own))
        #expect(bar.homeWallId == own)
    }

    @Test func aFailedReadIsNotSaidWhenTheBarReadNoneMeanwhile() async {
        let (model, bar, opened) = await start(status: 503, meanwhile: nil)
        #expect(opened == nil)
        #expect(!model.couldNotRead)
        #expect(bar.home == .some(nil))
    }

    @Test func ownWallsShowWhileThePublicListHasNotAnswered() async {
        let own = own
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path() == WallPaths.meWalls
                ? (200, Data(#"[{"id":"\#(own)","name":"Own","memberCount":1,"hasPhoto":false}]"#.utf8)) : (404, Data())
        }
        let publicWalls = PublicWallsAPI(
            instance: PublicWallsAPI.origin, origin: URL(string: "https://silent.test")!,
            session: SilentURLProtocol.session())
        let model = ChooseHomeModel(
            service: APIProfileService(client: APIClient(baseURL: base, session: session)), publicWalls: publicWalls)
        let loading = Task { await model.load() }
        for _ in 0..<200 where model.mine == .loading {
            try? await Task.sleep(for: .milliseconds(20))
        }
        #expect(model.mine == .loaded([MeWall(id: own, name: "Own", memberCount: 1, hasPhoto: false, photoSha: nil)]))
        #expect(model.others.isEmpty)
        loading.cancel()
        await loading.value
    }

    @Test func noHomeWallAsksWithOwnWallsThenPublicOnesWithoutThem() async {
        let (model, _) = model()
        let bar = TabBarState()
        #expect(await model.start(bar) == nil)
        #expect(bar.home == .some(nil))
        #expect(model.mine == .loaded([MeWall(id: own, name: "Own", memberCount: 1, hasPhoto: false, photoSha: nil)]))
        #expect(model.others.map(\.name) == ["Open"])
        await model.loadMore()
        #expect(model.others.map(\.name) == ["Open", "Later"])
        #expect(model.nextPage == nil)
    }

    @Test func aHomeWallNotReadYetIsReadAndOpenedNotAskedFor() async {
        let (model, _) = model(home: own)
        let bar = TabBarState()
        #expect(await model.start(bar) == .wall(own))
        #expect(bar.homeWallId == own)
        #expect(model.mine == .loading)
    }

    @Test func aHomeWallThatCannotBeReadIsSaidSo() async {
        let (model, _) = model(profileStatus: 503)
        let bar = TabBarState()
        #expect(await model.start(bar) == nil)
        #expect(model.couldNotRead)
        #expect(bar.home == nil)
        #expect(model.mine == .loading)
    }

    @Test func aChosenWallIsSavedAndTheBarKnowsItAtOnce() async throws {
        let (model, base) = model()
        let bar = TabBarState()
        _ = await model.start(bar)
        await model.choose(.wall(own), bar: bar)
        #expect(bar.homeWallId == own)
        #expect(model.saveError == nil)
        #expect(await model.start(bar) == .wall(own))
        let patch = try #require(StubURLProtocol.recorded(for: base).first { $0.httpMethod == "PATCH" })
        #expect(Self.sent(in: patch) == own)
    }

    @Test func aPublicWallCanBeHome() async {
        let (model, _) = model()
        let bar = TabBarState()
        _ = await model.start(bar)
        await model.choose(.wall(open), bar: bar)
        #expect(bar.homeWallId == open)
        #expect(bar.visitedWallId == open)
        await model.choose(.wall(own), bar: bar)
        #expect(bar.visitedWallId == nil)
    }

    @Test func aRefusedSaveIsSaidAndChangesNothing() async {
        let (model, _) = model(saveStatus: 400)
        let bar = TabBarState()
        _ = await model.start(bar)
        await model.choose(.wall(own), bar: bar)
        #expect(model.saveError == "Your home wall was not saved. Please try again.")
        #expect(bar.home == .some(nil))
    }

    @Test func askedAgainWhileTheGymsAreReadTheyAreReadAnew() async {
        let (session, base) = StubURLProtocol.session { request in
            switch request.url?.path() ?? "" {
            case WallPaths.meWalls:
                return (200, Data("[]".utf8))
            case GymPaths.gyms:
                // Long enough for the second load to come while this one runs.
                Thread.sleep(forTimeInterval: 0.3)
                return (200, Data(#"{"gyms":[{"id":"\#(UUID())","name":"Hall","address":"a","isHidden":false}],"nextPage":null}"#.utf8))
            default:
                return (404, Data())
            }
        }
        let client = APIClient(baseURL: base, session: session)
        let model = ChooseHomeModel(
            service: APIProfileService(client: client), publicWalls: nil, gyms: APIGymService(client: client))
        let first = Task { await model.load(withGyms: true) }
        for _ in 0..<200 where !StubURLProtocol.recorded(for: base).contains(where: { $0.url?.path() == GymPaths.gyms }) {
            try? await Task.sleep(for: .milliseconds(5))
        }
        first.cancel()
        await model.load(withGyms: true)
        await first.value
        #expect(model.gyms.map(\.name) == ["Hall"] && !model.gymsFailed)
    }

    @Test func askedAgainWhileThePublicWallsAreReadTheyAreReadAnew() async throws {
        let (session, base) = StubURLProtocol.session { request in
            guard request.url?.path() == PublicWallsAPI.path else {
                return (200, Data("[]".utf8))
            }
            // Long enough for the second load to come while this one runs.
            Thread.sleep(forTimeInterval: 0.3)
            return (200, Data(#"{"walls":[{"id":"\#(UUID())","name":"Barn"}],"nextPage":null}"#.utf8))
        }
        let api = try #require(PublicWallsAPI(instance: PublicWallsAPI.origin, origin: base, session: session))
        let model = ChooseHomeModel(
            service: APIProfileService(client: APIClient(baseURL: base, session: session)), publicWalls: api)
        let first = Task { await model.load() }
        for _ in 0..<200 where !StubURLProtocol.recorded(for: base).contains(where: { $0.url?.path() == PublicWallsAPI.path }) {
            try? await Task.sleep(for: .milliseconds(5))
        }
        first.cancel()
        await model.load()
        await first.value
        #expect(model.others.map(\.name) == ["Barn"] && model.nextPage == nil && !model.publicFailed)
    }
}
