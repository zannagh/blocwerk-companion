import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// "Add a wall" to a gym: public from the start, so every point is confirmed first, and never made twice.
@MainActor
struct GymWallCreateTests {
    private let gymId = UUID(uuidString: "0b9d6f1e-2a53-4c0e-8f5b-7a1d3c9e4f20")!
    private let wallId = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10")!

    private var created: Data {
        Data(#"{"wallId":"\#(wallId.uuidString.lowercased())","name":"Spray","description":null,"angle":30}"#.utf8)
    }

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPWallAdminService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (HTTPWallAdminService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func model(confirmed: Bool = true) -> WallCreateModel {
        let model = WallCreateModel(memory: .isolated(), gymId: gymId)
        model.form = WallCreateForm(name: "Spray", angle: 30)
        model.checklist = PublicWallChecklist(visitorsSee: confirmed, photosLookedOver: confirmed, membersKnow: confirmed)
        return model
    }

    @Test func theWallIsMadeInTheGymWithWhatWasConfirmed() async throws {
        let created = created
        let (admin, base) = service { _ in (200, created) }
        let model = model()
        await model.submit(admin)
        #expect(model.phase == .created(wallId, photoProblem: nil))
        let sent = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(sent.httpMethod == "POST")
        #expect(sent.url?.path() == "/api/v1/gyms/\(WallPaths.id(gymId))/walls")
        let body = try JSONDecoder().decode(GymWallCreateRequest.self, from: sent.httpBody ?? Data())
        #expect(body.clientRequestId == model.requestId && body.name == "Spray" && body.angle == 30)
        #expect(body.visitorsSeeTheWall && body.photosLookedOver && body.settersAgreed)
    }

    @Test(arguments: 0..<3)
    func onePointMissingSendsNothing(missing: Int) async {
        let (admin, base) = service { _ in (200, Data()) }
        let model = model()
        model.checklist = PublicWallChecklist(
            visitorsSee: missing != 0, photosLookedOver: missing != 1, membersKnow: missing != 2)
        #expect(!model.canSubmit)
        await model.submit(admin)
        #expect(model.failure == WallCreateModel.pointsMissing)
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
    }

    @Test func aHomeWallHasNoPointsToConfirm() {
        let model = WallCreateModel(memory: .isolated())
        model.form = WallCreateForm(name: "Garage")
        #expect(model.canSubmit && !model.lacksPoints)
    }

    @Test func aRefusalShowsTheServersWords() async {
        let (admin, _) = service { _ in (403, Data(#"{"message":"Only the people who run a gym add walls to it."}"#.utf8)) }
        let model = model()
        await model.submit(admin)
        #expect(model.failure == "Only the people who run a gym add walls to it.")
        #expect(model.phase == .editing)
    }

    @Test(arguments: [StubURLProtocol.offline, 502])
    func afterALostAnswerTheNextTapAsksForTheSameWall(status: Int) async throws {
        let created = created
        let calls = Mutex(0)
        let (admin, base) = service { _ in
            calls.withLock { value -> Int in value += 1; return value } == 1 ? (status, Data()) : (200, created)
        }
        let model = model()
        await model.submit(admin)
        #expect(model.phase == .editing && model.mayHaveCreated)
        #expect(model.failure?.contains("may or may not have been made") == true)
        await model.submit(admin)
        #expect(model.phase == .created(wallId, photoProblem: nil))
        let ids = try StubURLProtocol.recorded(for: base).map {
            try JSONDecoder().decode(GymWallCreateRequest.self, from: $0.httpBody ?? Data()).clientRequestId
        }
        #expect(ids.count == 2 && Set(ids).count == 1)
    }

    @Test func anOlderInstanceOffersTheWeb() async {
        let (admin, _) = service { _ in (405, Data()) }
        let model = model()
        await model.submit(admin)
        #expect(model.isUnavailable && !model.mayHaveCreated)
        let route = WallRoute.createGymWall(gymId: gymId, gymName: "Nord")
        #expect(route.webPath == "/gyms/\(WallPaths.id(gymId))/walls/create")
        #expect(route.isWork && route.wallId == nil)
    }
}
