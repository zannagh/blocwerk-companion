import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The owner's "public wall" setting, as the device routes have it.
@MainActor
struct PublicWallSettingTests {
    private let wall = UUID()

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPPublicWallService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (HTTPPublicWallService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session)), base)
    }

    nonisolated private static func json(isPublic: Bool, more: String = "") -> Data {
        Data("{\"available\":true,\"isPublic\":\(isPublic)\(more)}".utf8)
    }

    private var ticked: PublicWallChecklist {
        PublicWallChecklist(visitorsSee: true, photosLookedOver: true, membersKnow: true)
    }

    @Test func goingPublicNeedsEveryPoint() async {
        let (service, base) = service { _ in (200, Self.json(isPublic: true)) }
        let model = PublicWallModel(wallId: wall)
        model.startConfirming()
        #expect(model.checklist == PublicWallChecklist())
        for incomplete in [
            PublicWallChecklist(), PublicWallChecklist(visitorsSee: true, photosLookedOver: true),
            PublicWallChecklist(visitorsSee: true, membersKnow: true), PublicWallChecklist(photosLookedOver: true, membersKnow: true),
        ] {
            model.checklist = incomplete
            await model.makePublic(with: service)
        }
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
    }

    @Test func goingPublicSendsTheThreePoints() async throws {
        let (service, base) = service { $0.httpMethod == "GET" ? (200, Self.json(isPublic: false)) : (200, Self.json(isPublic: true)) }
        let model = PublicWallModel(wallId: wall)
        await model.load(from: service)
        #expect(model.setting?.isPublic == false)
        model.startConfirming()
        model.checklist = ticked
        await model.makePublic(with: service)
        #expect(model.setting?.isPublic == true)
        #expect(model.message == "The wall is public now.")
        #expect(!model.isConfirming)
        #expect(model.checklist == PublicWallChecklist())
        let sent = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(sent.httpMethod == "PUT")
        #expect(sent.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/public")
        #expect(try JSONDecoder().decode([String: Bool].self, from: sent.httpBody ?? Data())
            == ["isPublic": true, "visitorsSeeTheWall": true, "photosLookedOver": true, "settersAgreed": true])
    }

    @Test func goingPrivateConfirmsNothing() async throws {
        let (service, base) = service { $0.httpMethod == "GET" ? (200, Self.json(isPublic: true)) : (200, Self.json(isPublic: false)) }
        let model = PublicWallModel(wallId: wall)
        await model.load(from: service)
        await model.makePrivate(with: service)
        #expect(model.setting?.isPublic == false)
        let sent = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(try JSONDecoder().decode([String: Bool].self, from: sent.httpBody ?? Data()) == ["isPublic": false])
    }

    @Test func aRefusalShowsItsSentenceAndWhatHolds() async {
        let (service, _) = service {
            $0.httpMethod == "GET" ? (200, Self.json(isPublic: false)) : (400, Data("{\"message\":\"The demo wall stays as it is.\"}".utf8))
        }
        let model = PublicWallModel(wallId: wall)
        await model.load(from: service)
        model.startConfirming()
        model.checklist = ticked
        await model.makePublic(with: service)
        #expect(model.message == "The demo wall stays as it is.")
        #expect(model.setting?.isPublic == false)
        #expect(!model.isUnclear)
        #expect(model.isConfirming)
    }

    @Test func anUnclearChangeSaysSoUntilTheSettingIsRead() async {
        let reads = Mutex(0)
        let (service, _) = service { request in
            guard request.httpMethod == "GET" else {
                return (502, Data())
            }
            // Read before the change, not right after it, and then again.
            return switch reads.withLock({ $0 += 1; return $0 }) {
            case 1: (200, Self.json(isPublic: false))
            case 2: (502, Data())
            default: (200, Self.json(isPublic: true))
            }
        }
        let model = PublicWallModel(wallId: wall)
        await model.load(from: service)
        model.startConfirming()
        model.checklist = ticked
        await model.makePublic(with: service)
        #expect(model.isUnclear)
        #expect(model.isShown)
        #expect(model.message == "The instance could not save this now. Try again later.")
        await model.load(from: service)
        #expect(!model.isUnclear)
        #expect(model.setting?.isPublic == true)
        #expect(!model.isConfirming)
        #expect(model.message?.hasPrefix("No clear answer arrived.") == true)
    }

    /// Switched off, a server without the route, a failed read, or a reader who is not the owner.
    @Test func whereNothingIsOfferedThereIsNoCard() async {
        let answers: [(Int, Data)] = [(404, Data()), (500, Data()), (200, Data("{\"available\":false,\"isPublic\":false}".utf8))]
        for answer in answers {
            let (service, _) = service { _ in answer }
            let model = PublicWallModel(wallId: wall)
            await model.load(from: service)
            #expect(!model.isShown)
        }
    }

    @Test func theCardGoesWhenPublicWallsAreSwitchedOff() async {
        let reads = Mutex(0)
        let (service, _) = service { _ in reads.withLock { $0 += 1; return $0 } == 1 ? (200, Self.json(isPublic: false)) : (404, Data()) }
        let model = PublicWallModel(wallId: wall)
        await model.load(from: service)
        #expect(model.isShown)
        await model.load(from: service)
        #expect(!model.isShown)
    }

    @Test func theLeaderboardIsOfferedOnlyByAServerThatSaysIt() async throws {
        let (older, _) = service { _ in (200, Self.json(isPublic: true)) }
        let model = PublicWallModel(wallId: wall)
        await model.load(from: older)
        #expect(model.setting?.leaderboardShown == nil)
        #expect(model.setting?.switchedOn == nil)

        let (newer, base) = service {
            (200, Self.json(isPublic: true, more: ",\"switchedOn\":true,\"leaderboardShown\":\($0.httpMethod == "PUT")"))
        }
        await model.load(from: newer)
        #expect(model.setting?.leaderboardShown == false)
        await model.showLeaderboard(true, with: newer)
        #expect(model.setting?.leaderboardShown == true)
        let sent = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(sent.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/public/leaderboard")
        #expect(try JSONDecoder().decode([String: Bool].self, from: sent.httpBody ?? Data()) == ["shown": true])
    }
}
