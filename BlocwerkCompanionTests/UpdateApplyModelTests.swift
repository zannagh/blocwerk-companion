import Foundation
import Synchronization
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

    @Test func aRunThatMovedOnIsReadAgainNotTriedAgain() async {
        let server = ApplyStubServer()
        let applied = #"{"error":"There is nothing to apply yet.","status":6,"currentDecisionsVersion":"v-41"}"#
        server.applies.withLock { $0 = [(409, applied)] }
        let (model, client) = setUp(server)
        await model.load(client)
        server.status.withLock { $0 = UpdateRunState.done }
        await model.apply(client)
        #expect(server.paths.withLock { $0.count { $0.hasSuffix("/apply") } } == 1)
        #expect(model.notice == "There is nothing to apply yet.")
        #expect(model.isFinished)
    }

    @Test func aRefusalWithoutAVersionIsReadAgainNotTriedAgain() async {
        let server = ApplyStubServer()
        let other = #"{"error":"The update is being checked against the new 3D model. Try again in a moment.","status":4}"#
        server.applies.withLock { $0 = [(409, other)] }
        let (model, client) = setUp(server)
        await model.load(client)
        await model.apply(client)
        #expect(server.paths.withLock { $0.count { $0.hasSuffix("/apply") } } == 1)
        #expect(server.paths.withLock { $0.count { $0.hasPrefix("GET ") } } == 4)
        #expect(model.run?.status == UpdateRunState.readyToApply)
    }

    @Test(.timeLimit(.minutes(1))) func aSecondDiscardWhileOneRunsSendsNothing() async {
        let server = ApplyStubServer()
        let (session, base) = StubURLProtocol.session { request in
            Thread.sleep(forTimeInterval: 0.3)
            return server.handle(request)
        }
        let client = APIClient(baseURL: base, session: session)
        let model = UpdateApplyModel(wallId: UpdateReviewFixture.wallId, runId: UpdateReviewFixture.runId)
        let first = Task { await model.discard(client) }
        while !model.isDiscarding {
            await Task.yield()
        }
        await model.discard(client)
        await first.value
        #expect(model.isDiscarded)
        #expect(server.paths.withLock { $0.count { $0.hasPrefix("DELETE ") } } == 1)
    }

    @Test func anApplyWithoutAnAnswerIsReadAgainAndFollowed() async {
        let server = ApplyStubServer()
        server.applies.withLock { $0 = [(504, "")] }
        let (model, client) = setUp(server)
        await model.load(client)
        // The Apply arrived despite the lost answer: applying at the next read, done at the one after.
        model.pause = { _ in
            server.status.withLock { $0 = $0 == UpdateRunState.readyToApply ? UpdateRunState.applying : UpdateRunState.done }
        }
        await model.apply(client)
        // Apply reads once and leaves the following to the page's task.
        #expect(model.run?.status == UpdateRunState.applying)
        #expect(server.paths.withLock { $0.count { $0.hasPrefix("GET ") } } == 4)
        await model.follow(client)
        #expect(model.isFinished)
        #expect(model.failure == nil)
        #expect(server.paths.withLock { $0.count { $0.hasSuffix("/apply") } } == 1)
    }

    @Test func anApplyThatDidNotArriveKeepsItsError() async {
        let server = ApplyStubServer()
        server.applies.withLock { $0 = [(504, "")] }
        let (model, client) = setUp(server)
        await model.load(client)
        await model.apply(client)
        #expect(model.run?.waitsForReview == true)
        #expect(model.failure != nil)
        #expect(server.paths.withLock { $0.count { $0.hasSuffix("/apply") } } == 1)
    }

    @Test func followingStopsAfterReadsFailInARow() async {
        let server = ApplyStubServer()
        server.status.withLock { $0 = UpdateRunState.applying }
        let (model, client) = setUp(server)
        await model.load(client)
        server.down.withLock { $0 = true }
        await model.follow(client)
        #expect(model.failure == UpdateApplyCopy.stoppedFollowing)
        #expect(server.paths.withLock { $0.count { $0.hasPrefix("GET ") } } == 2 + UpdateApplyModel.followFailureLimit)
    }

    @Test(.timeLimit(.minutes(1))) func followingEndsWhenTheViewsTaskIsCancelled() async {
        let server = ApplyStubServer()
        server.status.withLock { $0 = UpdateRunState.applying }
        let (model, client) = setUp(server)
        let pauses = Mutex(0)
        let (thirdPause, reached) = AsyncStream.makeStream(of: Void.self)
        // The third wait lasts until the task is cancelled.
        model.pause = { _ in
            let count = pauses.withLock { count in
                count += 1
                return count
            }
            if count == 3 {
                reached.yield()
                try? await Task.sleep(for: .seconds(3600))
            }
        }
        await model.load(client)
        let task = Task { await model.followWhenAsked(client) }
        for await _ in thirdPause {
            break
        }
        task.cancel()
        await task.value
        #expect(pauses.withLock { $0 } == 3)
    }

    @Test func anApplyNeverPickedUpIsGivenUpOnAndMayBeSentAgain() async {
        let server = ApplyStubServer()
        server.picksUp.withLock { $0 = false }
        let (model, client) = setUp(server)
        await model.load(client)
        await model.apply(client)
        #expect(!model.mayApply(writing: false))
        await model.follow(client)
        #expect(model.notice == UpdateApplyCopy.applyNotPickedUp)
        #expect(model.failure == nil)
        #expect(model.mayApply(writing: false))
    }

    @Test func followingThatStopsOnFailuresLetsApplyBeSentAgain() async {
        let server = ApplyStubServer()
        server.picksUp.withLock { $0 = false }
        let (model, client) = setUp(server)
        await model.load(client)
        await model.apply(client)
        server.down.withLock { $0 = true }
        await model.follow(client)
        #expect(model.failure == UpdateApplyCopy.stoppedFollowing)
        #expect(model.mayApply(writing: false))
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

    @Test func trainingPhotosAreOfferedOnlyForAnAppliedUpdate() async {
        let cases = [(UpdateRunState.done, true), (UpdateRunState.failed, false), (UpdateRunState.discarded, false)]
        for (status, isOffered) in cases {
            let server = ApplyStubServer()
            server.status.withLock { $0 = status }
            let (model, client) = setUp(server)
            await model.load(client)
            #expect(model.offersTraining == isOffered)
        }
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
