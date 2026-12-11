import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct UpdateApplyModelTests {
    private func setUp(_ server: ApplyStubServer) -> (UpdateApplyModel, APIClient) {
        let (session, base) = StubURLProtocol.session { server.handle($0) }
        let model = UpdateApplyModel(wallId: UpdateReviewFixture.wallId, runId: UpdateReviewFixture.runId)
        model.pause = { _ in }
        return (model, APIClient(baseURL: base, session: session))
    }

    @Test func applyNamesTheVersionReadAndFollowsTheRunToDone() async throws {
        let server = ApplyStubServer()
        let (model, client) = setUp(server)
        await model.load(client)
        #expect(model.mayApply(writing: false))
        #expect(!model.mayApply(writing: true))
        await model.apply(client)
        #expect(model.run?.status == UpdateRunState.done)
        #expect(model.isFinished)
        #expect(UpdateApplyCopy.done(try #require(model.run)) == "Done. The new photos and holds are live. 2 findings are left for the wall look-over.")
    }

    @Test func aChangedUpdateIsReadAgainAndNeverAppliedBlind() async {
        let server = ApplyStubServer()
        server.applies.withLock { $0 = [(409, #"{"error":"The summary changed.","status":4,"currentDecisionsVersion":"v-42"}"#)] }
        let (model, client) = setUp(server)
        await model.load(client)
        server.version.withLock { $0 = "v-42" }
        await model.apply(client)
        #expect(model.notice == "The summary changed.")
        #expect(model.read?.decisionsVersion == "v-42")
        #expect(server.paths.withLock { $0.count { $0.hasSuffix("/apply") } } == 1)
        #expect(model.run?.status == UpdateRunState.readyToApply)
    }

    @Test func aWallHeldByThe3DCheckIsTriedAgainWithTheSameVersion() async {
        let server = ApplyStubServer()
        let held = #"{"error":"The update is being checked against the new 3D model. Try again in a moment.","status":4,"currentDecisionsVersion":"v-41"}"#
        server.applies.withLock { $0 = [(409, held), (409, held)] }
        let (model, client) = setUp(server)
        await model.load(client)
        await model.apply(client)
        #expect(server.paths.withLock { $0.count { $0.hasSuffix("/apply") } } == 3)
        #expect(model.run?.status == UpdateRunState.done)
    }

    @Test func aPending3DCheckIsStartedOnceAndApplyWaitsForIt() async {
        let server = ApplyStubServer()
        server.check3D.withLock { $0 = true }
        let (model, client) = setUp(server)
        await model.load(client)
        #expect(!model.mayApply(writing: false))
        await model.follow(client)
        #expect(model.mayApply(writing: false))
        #expect(server.paths.withLock { $0.count { $0.hasSuffix("/recheck") } } == 1)
    }

    @Test func discardThrowsTheUpdateAway() async {
        let server = ApplyStubServer()
        let (model, client) = setUp(server)
        await model.discard(client)
        #expect(model.isDiscarded)
        #expect(server.paths.withLock { $0.last?.hasPrefix("DELETE ") == true })
    }

    @Test func theNumbersAreTheWebs() {
        var summary = RefreshSummary()
        summary.refound = 10
        summary.keptInPlace = 2
        #expect(UpdateNumber.of(summary).map(\.label) == ["found again", "new", "not found", "replaced", "boulders affected"])
        #expect(UpdateNumber.of(summary)[2].attention)
        summary.fullRevision = RefreshFullRevision(holdsCreated: 80, oldHoldsRetired: 70, bouldersArchived: ["A", "B"])
        #expect(UpdateNumber.of(summary).map(\.value) == [80, 70, 2])
        #expect(UpdateApplyCopy.applyLabel(summary) == "Start the wall over")
    }
}
