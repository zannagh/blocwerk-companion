import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct LookOverGroupsModelTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    nonisolated private static let state =
        #"{"pending":true,"openFindings":2,"canLookOver":true,"bouldersMarked":0,"moreBoulders":0,"missingHolds":0}"#
    nonisolated private static let two =
        #"{"state":\#(state),"findings":[{"id":"6b1b0c2e-3333-4a6f-9c11-000000000001","kind":1,"status":0,"boulders":[]},{"id":"6b1b0c2e-3333-4a6f-9c11-000000000002","kind":1,"status":0,"boulders":[]}]}"#
    nonisolated private static let none = #"{"state":\#(state),"findings":[]}"#

    private func model(bulk: Int) -> (LookOverGroupsModel, APIClient, ReadCount) {
        let reads = ReadCount()
        let (session, base) = StubURLProtocol.session { request in
            if request.url?.path().hasSuffix("/findings") == true {
                let read = reads.count.withLock { $0 += 1; return $0 }
                return (200, Data((read == 1 ? Self.two : Self.none).utf8))
            }
            return bulk == 200
                ? (200, Data(#"{"result":{"settled":2,"asked":2},"state":\#(Self.state)}"#.utf8))
                : (bulk, Data())
        }
        return (LookOverGroupsModel(wallId: wall), APIClient(baseURL: base, session: session), reads)
    }

    @Test func aGroupActionSaysWhatItDidAndReadsTheFindingsAgain() async throws {
        let (model, client, reads) = model(bulk: 200)
        await model.load(client)
        let action = try #require(model.actions.first)
        await model.run(action, client: client)
        #expect(model.notice == "2 answered.")
        #expect(reads.count.withLock { $0 } == 2)
        #expect(model.actions.isEmpty)
    }

    @Test func answeredMeanwhileSaysSoAndReadsTheFindingsAgain() async throws {
        let (model, client, reads) = model(bulk: 409)
        await model.load(client)
        let action = try #require(model.actions.first)
        await model.run(action, client: client)
        #expect(model.notice == "Some of these were answered meanwhile. The list was read again; check what is left.")
        #expect(reads.count.withLock { $0 } == 2)
    }

    @Test func aSignedOutDeviceGetsNoSecondSentence() async throws {
        let (model, client, _) = model(bulk: 401)
        await model.load(client)
        let action = try #require(model.actions.first)
        await model.run(action, client: client)
        #expect(model.notice == nil)
    }
}

/// How often the findings were read.
final class ReadCount: Sendable {
    let count = Mutex(0)
}
