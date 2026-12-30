import Foundation
import os
import Testing
@testable import Blocwerk

/// Taking a wall out of its gym. It can't be put back, so what is said of it is what stands.
@MainActor
struct WallGymTests {
    private let wide = WallFixtureIDs.wide
    private nonisolated static let inGym = Data(
        #"{"gymId":"0b9d6f1e-2a53-4c0e-8f5b-7a1d3c9e4f20","gymName":"Nord","isOwner":true}"#.utf8)

    /// The wall is in a gym; taking it out is answered by `change`, and a read after it by `after`.
    private func model(change: Int, refusal: String = "", after: (Int, Data)) async -> (WallGymModel, HTTPWallAdminService, URL) {
        let changed = OSAllocatedUnfairLock(initialState: false)
        let (session, base) = StubURLProtocol.session { request in
            if request.httpMethod == "DELETE" {
                changed.withLock { $0 = true }
                return (change, Data(refusal.utf8))
            }
            return changed.withLock { $0 } ? after : (200, Self.inGym)
        }
        let service = HTTPWallAdminService(client: APIClient(baseURL: base, session: session))
        let model = WallGymModel(wallId: wide)
        await model.load(service)
        return (model, service, base)
    }

    @Test func theWallIsTakenOut() async throws {
        let (model, service, base) = await model(change: 204, after: (204, Data()))
        #expect(model.gym?.gymName == "Nord" && model.left == nil)
        await model.takeOut(service)
        #expect(model.left?.isOwner == true && model.message == nil)
        let sent = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(sent.httpMethod == "DELETE" && sent.url?.path() == "/api/v1/walls/\(WallPaths.id(wide))/gym")
    }

    @Test(arguments: [204, 404, 500])
    func withoutAGymToLeaveThereIsNoCard(status: Int) async {
        let (session, base) = StubURLProtocol.session { _ in (status, Data()) }
        let model = WallGymModel(wallId: wide)
        await model.load(HTTPWallAdminService(client: APIClient(baseURL: base, session: session)))
        #expect(model.gym == nil && model.message == nil)
    }

    @Test func aRefusalShowsTheServersWords() async {
        let words = "The wall or its gym changed in the meantime."
        let (model, service, _) = await model(change: 409, refusal: #"{"message":"\#(words)"}"#, after: (200, Self.inGym))
        await model.takeOut(service)
        #expect(model.message == words && model.left == nil && !model.isUnclear)
    }

    @Test(arguments: [StubURLProtocol.offline, 502])
    func aLostAnswerIsLookedUp(status: Int) async {
        let (gone, service, _) = await model(change: status, after: (204, Data()))
        await gone.takeOut(service)
        #expect(gone.left != nil)
        let (still, other, _) = await model(change: status, after: (200, Self.inGym))
        await still.takeOut(other)
        #expect(still.left == nil && still.message?.hasSuffix("The wall is still in the gym.") == true)
    }

    @Test func whenNothingCanBeReadOnlyLookingAgainIsLeft() async {
        let (model, service, base) = await model(change: 502, after: (502, Data()))
        await model.takeOut(service)
        #expect(model.isUnclear && model.left == nil)
        await model.takeOut(service)
        #expect(StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "DELETE" }.count == 1)
        await model.checkAgain(service)
        #expect(model.isUnclear && model.left == nil)
    }

    @Test func theQuestionSaysWhoKeepsTheWall() {
        #expect(WallGym(gymId: wide, gymName: "Nord", isOwner: true).question.hasSuffix(". It can't be put back into the gym."))
        #expect(WallGym(gymId: wide, gymName: "Nord", isOwner: false).question.contains("It stays with its owner"))
    }
}
