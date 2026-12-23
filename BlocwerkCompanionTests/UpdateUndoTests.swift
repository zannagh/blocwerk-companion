import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// Undoing a wall's last update, as the device routes have it.
@MainActor
struct UpdateUndoTests {
    private let wall = UUID()
    private let record = UUID()
    private let nothing = Data("{\"offer\":null,\"blocked\":null}".utf8)

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPUpdateUndoService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (HTTPUpdateUndoService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session)), base)
    }

    private func posts(_ base: URL) -> [URLRequest] {
        StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }
    }

    private func json(version: String = "v1", kept: [String] = [], model: String = "unchanged") -> Data {
        let names = kept.map { "\"\($0)\"" }.joined(separator: ",")
        return Data("""
        {"offer":{"recordId":"\(record)","version":"\(version)","appliedAt":"2026-12-16T10:00:00+00:00",
        "until":"2026-12-23T10:00:00+00:00","panels":2,"bouldersKept":[\(names)],"bouldersEdited":[],"holdsLeft":[],
        "holdsBack":[],"linksLost":0,"model":"\(model)"},"blocked":null}
        """.utf8)
    }

    @Test func undoesTheUpdateThatWasShown() async throws {
        let body = json(model: "hidden")
        let nothing = nothing
        let isUndone = Mutex(false)
        let (service, base) = service { request in
            if request.httpMethod == "POST" {
                isUndone.withLock { $0 = true }
                return (204, Data())
            }
            return (200, isUndone.withLock { $0 } ? nothing : body)
        }
        let model = UpdateUndoModel(wallId: wall)
        await model.load(from: service)
        let offer = try #require(model.state?.offer)
        #expect(await model.undo(offer, with: service))
        #expect(model.state?.offer == nil)
        #expect(model.failure == nil)
        #expect(model.done?.hasPrefix("The update was undone. The 3D model shows the undone version") == true)
        let sent = try #require(posts(base).first)
        #expect(posts(base).count == 1)
        #expect(sent.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/update-undo")
        #expect(try JSONDecoder().decode([String: String].self, from: sent.httpBody ?? Data())
            == ["recordId": WallPaths.id(record), "version": "v1"])
    }

    @Test func aWallThatChangedSinceShowsTheNewOffer() async throws {
        let before = json()
        let after = json(version: "v2", kept: ["Set since"])
        let reads = Mutex(0)
        let (service, base) = service { request in
            guard request.httpMethod == "GET" else {
                return (409, Data("{\"message\":\"The wall changed since.\"}".utf8))
            }
            return (200, reads.withLock { $0 += 1; return $0 } == 1 ? before : after)
        }
        let model = UpdateUndoModel(wallId: wall)
        await model.load(from: service)
        _ = await model.undo(try #require(model.state?.offer), with: service)
        #expect(model.failure == "The wall changed since.")
        #expect(model.done == nil)
        #expect(model.state?.offer?.version == "v2")
        #expect(model.state?.offer?.bouldersKept == ["Set since"])
        #expect(posts(base).count == 1)
    }

    /// Without a new answer the old offer is not left to be tapped again.
    @Test func aLostAnswerDropsTheOffer() async throws {
        let body = json()
        let reads = Mutex(0)
        let (service, base) = service { request in
            request.httpMethod == "GET" && reads.withLock { $0 += 1; return $0 } == 1 ? (200, body) : (502, Data())
        }
        let model = UpdateUndoModel(wallId: wall)
        await model.load(from: service)
        _ = await model.undo(try #require(model.state?.offer), with: service)
        #expect(model.state?.offer == nil)
        #expect(model.failure == "The update could not be undone. Look at the wall before you try again.")
        #expect(model.isShown)
        #expect(posts(base).count == 1)
    }

    @Test func theReasonAgainstItIsShown() async {
        let (service, _) = service { _ in (200, Data("{\"offer\":null,\"blocked\":\"Another update is open.\"}".utf8)) }
        let model = UpdateUndoModel(wallId: wall)
        await model.load(from: service)
        #expect(model.state?.blocked == "Another update is open.")
        #expect(model.isShown)
    }

    @Test func whereThereIsNothingToUndoThereIsNoCard() async {
        let body = json()
        for (status, data) in [(403, Data()), (404, Data()), (200, nothing)] {
            let reads = Mutex(0)
            let (service, _) = service { _ in reads.withLock { $0 += 1; return $0 } == 1 ? (status, data) : (200, body) }
            let model = UpdateUndoModel(wallId: wall)
            await model.load(from: service)
            #expect(!model.isShown)
            await model.load(from: service)
            #expect(model.isShown)
        }
    }

    @Test func theWordsAreTheWebsites() {
        func offer(kept: [String] = [], left: [String] = [], back: [String] = [], links: Int = 0) -> UpdateUndoOffer {
            UpdateUndoOffer(
                recordId: record, version: "v1", appliedAt: .now, until: .now, panels: 1, bouldersKept: kept, bouldersEdited: ["C"],
                holdsLeft: left, holdsBack: back, linksLost: links, model: "unchanged")
        }
        #expect(UpdateUndoText.consequence(offer()) == "Everything done since comes along.")
        #expect(UpdateUndoText.consequence(offer(kept: ["A"], left: ["1", "2"], back: ["3"]))
            == "1 boulder and the work on 2 holds listed above stay with the undone version. 1 deleted hold will be back.")
        #expect(UpdateUndoText.links(offer(links: 2)) == "2 hold links made since cannot come along.")
        #expect(UpdateUndoText.links(offer()) == nil)
        #expect(UpdateUndoText.lists(offer(kept: ["A"])).map(\.names) == [["A"], ["C"]])
        #expect(UpdateUndoText.undone(offer()) == "The update was undone.")
    }
}
