import CoreGraphics
import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

/// "It is this hold" and "It is here": what is sent, what a lost answer came to, the way through the missing holds and
/// their words.
@MainActor
struct LookOverPhotoTests {
    nonisolated private static let id = "6b1b0c2e-4444-4a6f-9c11-000000000001"
    nonisolated private static let target = "6b1b0c2e-4444-4a6f-9c11-000000000002"

    private func sent(_ place: LookOverPlace) throws -> [String: Any] {
        let body = LookOverAnswerBody(
            answer: place.answer, expectedBoulderIds: [UUID()], targetHoldId: place.holdId, spot: place.spot)
        return try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(body)) as? [String: Any])
    }

    @Test func theBodiesNameTheHoldOrTheSpot() throws {
        let hold = UUID(), panel = UUID()
        let same = try sent(.hold(hold))
        #expect(same["answer"] as? String == "Reassign")
        #expect(same["targetHoldId"] as? String == hold.uuidString)
        #expect(same["spot"] == nil)
        let here = try sent(.spot(panelId: panel, x: 0.25, y: 0.75))
        #expect(here["answer"] as? String == "Moved")
        #expect(here["targetHoldId"] == nil)
        let spot = try #require(here["spot"] as? [String: Any])
        #expect(spot["panelId"] as? String == panel.uuidString)
        #expect(spot["x"] as? Double == 0.25 && spot["y"] as? Double == 0.75)
    }

    nonisolated private static func read(_ finding: String) -> Data {
        let state = #"{"pending":true,"openFindings":1,"canLookOver":true,"bouldersMarked":0,"moreBoulders":0,"missingHolds":1}"#
        let one = #"{"id":"\#(id)","kind":6,"holdId":"\#(id)","answers":[0,2],"boulders":[],\#(finding)}"#
        return Data(#"{"state":\#(state),"findings":[\#(one)]}"#.utf8)
    }

    /// The finding after an answer at `place` whose reply got lost, when the findings then say `after`.
    private func lost(_ place: LookOverPlace, after: String) async throws -> LookOverDeckModel {
        let wrote = Mutex(false)
        let (session, base) = StubURLProtocol.session { request in
            if request.httpMethod == "POST" {
                wrote.withLock { $0 = true }
                return (StubURLProtocol.offline, Data())
            }
            return (200, Self.read(wrote.withLock { $0 } ? after : #""status":0,"holdKept":true"#))
        }
        let model = LookOverDeckModel(wallId: UUID())
        let client = APIClient(baseURL: base, session: session)
        await model.load(client)
        let finding = try #require(model.current)
        await model.answer(finding, place.answer, place: place, client: client)
        return model
    }

    @Test func aLostReassignIsDoneOnlyWithTheWantedHold() async throws {
        let wanted = try #require(UUID(uuidString: Self.target))
        let after = #""status":1,"answer":4,"answeredBy":"Sam","otherHoldId":"\#(Self.target)""#
        let done = try await lost(.hold(wanted), after: after)
        #expect(done.failure == nil && done.lastId != nil)
        let other = try await lost(.hold(UUID()), after: after)
        #expect(other.failure == "This was answered meanwhile: Is a hold on the new photo · Sam.")
        #expect(other.lastId == nil)
    }

    @Test func aLostMoveIsDoneWhenTheFindingSaysMoved() async throws {
        let here = LookOverPlace.spot(panelId: UUID(), x: 0.5, y: 0.5)
        let done = try await lost(here, after: #""status":1,"answer":5,"answeredBy":"Sam""#)
        #expect(done.failure == nil && done.lastId != nil)
        let gone = try await lost(here, after: #""status":1,"answer":2,"answeredBy":"Sam""#)
        #expect(gone.failure == "This was answered meanwhile: Hold removed · Sam.")
    }

    /// Asks for the photo's size are answered as `sizes` says, one after the other; nil is a failure.
    private func photoModel(sizes: [CGSize?]) async throws -> (model: LookOverPhotoModel, client: APIClient, asked: () -> Int) {
        let asks = Mutex(0)
        let holds = #"[{"id":"\#(Self.id)","x":0.2,"y":0.2,"radius":0.04,"kept":true},{"id":"\#(Self.target)","x":0.5,"y":0.5,"radius":0.04}]"#
        let (session, base) = StubURLProtocol.session { request in
            let path = request.url?.path() ?? ""
            if path.hasSuffix("panel-size") {
                let at = asks.withLock { count in
                    count += 1
                    return count - 1
                }
                guard at < sizes.count, let size = sizes[at] else {
                    return (500, Data())
                }
                return (200, Data(#"{"width":\#(size.width),"height":\#(size.height)}"#.utf8))
            }
            if path.hasSuffix("holds") {
                return (200, Data(holds.utf8))
            }
            return (200, Self.read(#""status":0,"holdKept":true,"canReassign":true,"panelId":"\#(Self.id)""#))
        }
        let deck = LookOverDeckModel(wallId: UUID())
        let client = APIClient(baseURL: base, session: session)
        await deck.load(client)
        let model = LookOverPhotoModel(deck: deck, start: try #require(deck.current), scope: .all)
        return (model, client, { asks.withLock { $0 } })
    }

    /// 2 pixels outside the circle of 48 on a photo of 900 by 1200.
    private let hairBeside = CGPoint(x: 0.5 + 50.0 / 900, y: 0.5)

    @Test func aSizeThatDoesNotComeLeavesTheKnownOne() async throws {
        let (model, client, _) = try await photoModel(sizes: [CGSize(width: 900, height: 1200), nil])
        let panel = try #require(model.current?.panelId)
        await model.read(panel, client: client) { _ in UIImage() }
        await model.deck.load(client)
        await model.read(panel, client: client) { _ in UIImage() }
        model.tap(hairBeside)
        #expect(model.place?.holdId == UUID(uuidString: Self.target))
    }

    @Test func aSizeThatNeverCameIsAskedForAgain() async throws {
        let (model, client, asked) = try await photoModel(sizes: [nil, CGSize(width: 900, height: 1200)])
        let panel = try #require(model.current?.panelId)
        await model.read(panel, client: client) { _ in UIImage() }
        await model.read(panel, client: client) { _ in UIImage() }
        model.tap(hairBeside)
        #expect(model.place?.holdId == UUID(uuidString: Self.target))
        await model.read(panel, client: client) { _ in UIImage() }
        #expect(asked() == 2)
    }

    @Test func onlyAMissingHoldOnAPhotoCanBePointedAt() {
        var finding = LookOverFindingMaking.finding(.notFound, holdKept: true)
        finding.panelId = UUID()
        finding.details.answers = [.settle, .removeHold]
        #expect(finding.canPointAtPhoto)
        var other = finding
        other.details.answers = [.settle]
        #expect(!other.canPointAtPhoto)
        other = finding
        other.panelId = nil
        #expect(!other.canPointAtPhoto)
        other = finding
        other.details.holdId = nil
        #expect(!other.canPointAtPhoto)
        #expect(!LookOverFindingMaking.answered(finding).canPointAtPhoto)
    }

    @Test func theWalkStartsAtTheAskedOneAndCountsHowFarOneHasCome() {
        let ids = [UUID(), UUID(), UUID()]
        var walk = LookOverWalk(ids, startingAt: ids[1])
        #expect(walk.current == ids[1] && walk.number == 1 && walk.total == 3)
        walk.keep(Set([ids[0], ids[2]]))
        #expect(walk.current == ids[2] && walk.number == 2)
        walk.skip()
        #expect(walk.current == ids[0] && walk.number == 3)
        walk.skip()
        #expect(walk.current == ids[2] && walk.number == 2)
        walk.keep([ids[0]])
        #expect(walk.current == ids[0] && walk.number == 3 && !walk.canSkip)
        walk.keep([])
        #expect(walk.current == nil)
    }

    private func finding(boulders: Int) -> LookOverFinding {
        LookOverFindingMaking.finding(.notFound, boulders: boulders, holdKept: true)
    }

    @Test func theQuestionsFollowTheNumberOfBoulders() {
        let same = LookOverPlace.hold(UUID()), here = LookOverPlace.spot(panelId: UUID(), x: 0, y: 0)
        let merged = "Is it this hold? The old hold is merged into it"
        #expect(LookOverCardCopy.placeQuestion(finding(boulders: 0), same) == "\(merged).")
        #expect(LookOverCardCopy.placeQuestion(finding(boulders: 1), same) == "\(merged), and 1 boulder (B0) uses it from now on.")
        #expect(LookOverCardCopy.placeQuestion(finding(boulders: 2), same) == "\(merged), and 2 boulders (B0, B1) use it from now on.")
        let moves = "Is the hold here now? It moves here with its outline"
        #expect(LookOverCardCopy.placeQuestion(finding(boulders: 0), here) == "\(moves), and is marked for review.")
        #expect(LookOverCardCopy.placeQuestion(finding(boulders: 1), here) == "\(moves) and its boulder, and is marked for review.")
        #expect(LookOverCardCopy.placeQuestion(finding(boulders: 3), here) == "\(moves) and its boulders, and is marked for review.")
        #expect(LookOverCardCopy.placeNote(here) == "This cannot be undone here.")
    }

    @Test func understoodOfAGoneHoldIsSaidToBeFinal() {
        var gone = LookOverFindingMaking.finding(.unsureMatch)
        gone.details.holdId = nil
        gone.details.answers = [.settle]
        #expect(LookOverCardCopy.finalNote(gone, isPending: true) == "“Understood” cannot be undone here.")
        var discarded = LookOverFindingMaking.finding(.discardedDetection)
        discarded.details.holdId = nil
        discarded.details.answers = [.settle]
        #expect(LookOverCardCopy.finalNote(discarded, isPending: true) == nil)
    }

    @Test func twoKindsOfOneTitleAreTwoSections() {
        var listing = LookOverListing()
        listing.take([LookOverFindingMaking.finding(.conflictingNew), LookOverFindingMaking.finding(.other)])
        let sections = listing.sections(.all)
        #expect(sections.count == 2)
        #expect(Set(sections.map(\.id)).count == 2)
    }
}
