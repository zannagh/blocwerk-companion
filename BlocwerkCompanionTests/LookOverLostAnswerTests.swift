import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A write whose reply got lost, was refused, or met an answer somebody else gave: what the findings read next say.
@MainActor
struct LookOverLostAnswerTests {
    nonisolated private static let id = "6b1b0c2e-3333-4a6f-9c11-000000000001"

    nonisolated private static func read(_ finding: String, pending: Bool = true) -> Data {
        let state = #"{"pending":\#(pending),"openFindings":1,"canLookOver":true,"bouldersMarked":0,"moreBoulders":0,"missingHolds":0}"#
        let one = #"{"id":"\#(id)","kind":1,"holdId":"\#(id)","answers":[0,1],"boulders":[],\#(finding)}"#
        return Data(#"{"state":\#(state),"findings":[\#(one)]}"#.utf8)
    }

    nonisolated private static let open = read(#""status":0"#)
    nonisolated private static let same = read(#""status":1,"answer":0,"answeredBy":"Sam""#)
    nonisolated private static let other = read(#""status":1,"answer":2,"answeredBy":"Sam""#)
    nonisolated private static let lost = StubURLProtocol.offline

    /// The first read says `open`; a write is answered with `status`; every read after it says `after` (nil: none).
    private func model(write status: Int, after: Data?, message: String = "") async throws -> (LookOverDeckModel, APIClient, LookOverFinding) {
        let wrote = Mutex(false)
        let (session, base) = StubURLProtocol.session { request in
            if request.httpMethod == "POST" {
                wrote.withLock { $0 = true }
                return (status, message.isEmpty ? Data() : Data(#"{"message":"\#(message)"}"#.utf8))
            }
            guard wrote.withLock({ $0 }) else {
                return (200, Self.open)
            }
            return after.map { (200, $0) } ?? (Self.lost, Data())
        }
        let model = LookOverDeckModel(wallId: UUID())
        let client = APIClient(baseURL: base, session: session)
        await model.load(client)
        return (model, client, try #require(model.current))
    }

    @Test(arguments: [StubURLProtocol.offline, 502])
    func aLostAnswerThatArrivedCountsAsDone(status: Int) async throws {
        let (model, client, finding) = try await model(write: status, after: Self.same, message: status == 502 ? "Bad gateway" : "")
        await model.answer(finding, .settle, client: client)
        #expect(model.failure == nil)
        #expect(model.lastId == finding.id)
    }

    @Test(arguments: [StubURLProtocol.offline, 409])
    func anAnswerSomebodyElseGaveIsSaid(status: Int) async throws {
        let (model, client, finding) = try await model(write: status, after: Self.other, message: status == 409 ? "Already answered." : "")
        await model.answer(finding, .settle, client: client)
        #expect(model.failure == "This was answered meanwhile: Hold removed · Sam.")
        #expect(model.lastId == nil)
        #expect(model.listing.findings.first?.isOpen == false)
    }

    @Test func aLostAnswerThatDidNotArriveSaysSoAsBefore() async throws {
        let (model, client, finding) = try await model(write: Self.lost, after: Self.open)
        await model.answer(finding, .settle, client: client)
        #expect(model.failure == "Could not reach the instance. Check your connection and try again.")
        #expect(!model.isStale)
    }

    @Test func aRefusalsOwnSentenceIsShownWhileTheFindingIsOpen() async throws {
        let (model, client, finding) = try await model(write: 409, after: Self.open, message: "Other boulders use this hold by now.")
        await model.answer(finding, .settle, client: client)
        #expect(model.failure == "Other boulders use this hold by now.")
    }

    @Test func withoutAReadNothingMoreIsAnsweredUntilOneWorked() async throws {
        let (model, client, finding) = try await model(write: Self.lost, after: nil)
        await model.answer(finding, .settle, client: client)
        #expect(model.failure == "It is not known whether the answer arrived. Pull down to read the findings again.")
        #expect(model.isStale)
        #expect(model.listing.findings.count == 1)
        await model.answer(finding, .settle, client: client)
        await model.finish(client: client)
        #expect(model.failure == LookOverFailure.unknown)
        #expect(!model.isFinished)
    }

    @Test func aRefusedAnswerIsNoUnknownOneEvenWithoutARead() async throws {
        let (model, client, finding) = try await model(write: 409, after: nil, message: "Other boulders use this hold by now.")
        await model.answer(finding, .settle, client: client)
        #expect(model.failure == "Other boulders use this hold by now.")
        #expect(!model.isStale)
    }

    @Test func aSignedOutDeviceGetsNoSecondSentence() async throws {
        let (model, client, finding) = try await model(write: 401, after: Self.open)
        await model.answer(finding, .settle, client: client)
        #expect(model.failure == nil)
        #expect(!model.isStale)
    }

    @Test func aLostUndoThatArrivedCountsAsDone() async throws {
        let (model, client, finding) = try await model(write: Self.lost, after: Self.open)
        await model.undo(finding, client: client)
        #expect(model.failure == nil)
    }

    @Test func anUndoMeetingAnotherAnswerSaysIt() async throws {
        let (model, client, finding) = try await model(write: 409, after: Self.other, message: "No.")
        await model.undo(finding, client: client)
        #expect(model.failure == "This was answered meanwhile: Hold removed · Sam.")
    }

    @Test func aLostFinishIsDoneWhenTheWallNoLongerWaits() async throws {
        let (model, client, _) = try await model(write: Self.lost, after: Self.read(#""status":0"#, pending: false))
        await model.finish(client: client)
        #expect(model.isFinished)
        #expect(model.failure == nil)
    }

    @Test func aLostDifferentHoldIsDoneWhenTheFindingTurnedIntoTheReplacedCase() async throws {
        let (model, client, finding) = try await model(write: Self.lost, after: Self.read(#""status":0,"converted":true"#))
        await model.answer(finding, .differentHold, client: client)
        #expect(model.failure == nil)
        #expect(model.lastId == finding.id)
    }

    @Test(arguments: [(1, "1 of 1 are answered now."), (0, "0 of 1 are answered now.")])
    func aLostGroupActionCountsWhatIsAnswered(status: Int, sentence: String) async throws {
        let (model, client, finding) = try await model(write: Self.lost, after: status == 1 ? Self.same : Self.open)
        let action = try #require(LookOverGroups.settle(.unsureMatch, [finding], scope: .all).first)
        await model.run(action, client: client)
        #expect(model.notice == sentence)
        #expect(model.failure == nil)
    }

    @Test(arguments: [
        (200, String?.some("1 answered."), String?.none),
        (409, String?.none, String?.some("Some of these were answered meanwhile. The list was read again; check what is left.")),
    ])
    func aGroupActionSaysWhatItDidOrWhyNot(status: Int, notice: String?, failure: String?) async throws {
        let (session, base) = StubURLProtocol.session { request in
            request.httpMethod == "POST"
                ? (status, Data(#"{"result":{"settled":1,"asked":1},"state":{"pending":true,"openFindings":0,"canLookOver":true,"bouldersMarked":0,"moreBoulders":0,"missingHolds":0}}"#.utf8))
                : (200, Self.open)
        }
        let model = LookOverDeckModel(wallId: UUID())
        let client = APIClient(baseURL: base, session: session)
        await model.load(client)
        let finding = try #require(model.current)
        await model.run(try #require(LookOverGroups.settle(.unsureMatch, [finding], scope: .all).first), client: client)
        #expect(model.notice == notice)
        #expect(model.failure == failure)
    }
}
