import Foundation
import Testing
@testable import Blocwerk

/// Joining and cutting labels in the hold editor: the labels held always belong to the stamp held, or count as old.
@MainActor
struct TrainingHoldToolsTests {
    private let photo = TrainingHoldSession()

    @Test func joiningIsOfferedOnlyWhereTheInstanceHasIt() async {
        let without = await photo.open(nil)
        #expect(without.session?.tools == nil && without.session?.model.offers == .labels)
        let with = await TrainingHoldSession().open(photo.routes())
        #expect(with.session?.model.takesDirections == false)
    }

    @Test func aJoinTakesTheNewStampWithTheLabelsOfIt() async throws {
        let editing = await photo.open(photo.routes())
        #expect(editing.session?.model.offers.joins == true)
        #expect(try await TrainingHoldSession.join(editing))
        #expect(editing.holder?.stamp == 2 && editing.holder?.holds.count == 2 && editing.holder?.isStale == false)
        #expect(editing.session?.model.holds.count == 2 && editing.session?.tools?.message == "Holds joined.")
    }

    @Test func aCutShowsBothParts() async throws {
        let editing = await photo.open(photo.routes())
        let session = try #require(editing.session)
        let tools = try #require(session.tools)
        tools.step = .split(
            session.model.holds[0].id, [], try JSONDecoder().decode(HoldSplitPreview.self, from: Data("{}".utf8)))
        #expect(await tools.split())
        await session.toolMadeChange()
        #expect(session.model.holds.count == 4 && editing.holder?.stamp == 2 && tools.message == "Hold cut in two.")
    }

    @Test func anUndoTakesTheStampAndTheLabelsBack() async throws {
        let editing = await photo.open(photo.routes())
        #expect(try await TrainingHoldSession.join(editing))
        await TrainingHoldSession.undo(try #require(editing.session))
        #expect(editing.holder?.stamp == 3 && editing.session?.model.holds.count == 3)
        #expect(editing.holder?.isStale == false && editing.session?.tools?.message == "Undone.")
    }

    @Test func anUndoRefusedOverSomebodyElsesSaveLeavesTheLabelsOld() async throws {
        let editing = await photo.open(photo.routes(.init(undoRefusal: "The labels changed since.")))
        #expect(try await TrainingHoldSession.join(editing))
        photo.service.state.withLock { $0.labels[photo.id]?.stamp += 1 }
        await TrainingHoldSession.undo(try #require(editing.session))
        #expect(editing.holder?.isStale == true)
        // The instance's sentence has its own full stop.
        #expect(editing.session?.tools?.message == "It could not be undone: The labels changed since.")
    }

    @Test func aSaveEndsTheUndo() async throws {
        let editing = await photo.open(photo.routes())
        #expect(try await TrainingHoldSession.join(editing))
        let session = try #require(editing.session)
        session.model.change(session.model.holds[0].id) { $0.x = 0.42 }
        await session.save()
        #expect(session.tools?.last == nil)
    }

    @Test func aJoinWhoseLabelsCannotBeReadLeavesThemOld() async throws {
        let editing = await photo.open(photo.routes(.init(readFails: true)))
        #expect(try await TrainingHoldSession.join(editing))
        #expect(editing.holder?.stamp == 1 && editing.holder?.isStale == true)
    }

    @Test func labelsSavedMeanwhileRefuseTheJoin() async throws {
        let refusal = APIError.rejected(message: "These labels were saved meanwhile from another page. Load the newest labels first.")
        let editing = await photo.open(photo.routes(.init(refusing: refusal)))
        #expect(try await TrainingHoldSession.join(editing) == false)
        #expect(editing.holder?.isStale == true && editing.session?.tools?.message == TrainingText.savedMeanwhile)
    }

    @Test func aJoinWithNoAnswerMayHaveArrived() async throws {
        let editing = await photo.open(photo.routes(.init(refusing: .status(502))))
        #expect(try await TrainingHoldSession.join(editing) == false)
        #expect(editing.holder?.isStale == true && editing.session?.tools?.message?.contains("Load the newest labels") == true)
    }

    @Test func aPreviewWithNoAnswerChangesNothing() async throws {
        let editing = await photo.open(photo.routes(.init(preview: .status(502))))
        #expect(try await TrainingHoldSession.join(editing) == false)
        #expect(editing.holder?.isStale == false && editing.session?.tools?.message == TrainingText.previewLost)
    }

    @Test func aHoldSomebodyElseRemovedOffersTheNewestLabels() async throws {
        let gone = APIError.rejected(message: "That hold is no longer there. Reload the page.")
        let editing = await photo.open(photo.routes(.init(preview: gone)))
        #expect(try await TrainingHoldSession.join(editing) == false)
        #expect(editing.holder?.isStale == true)
    }

    @Test func aReadAfterADiscardWaitsForTheTool() async throws {
        let editing = await photo.open(photo.routes())
        let session = try #require(editing.session)
        photo.service.state.withLock { $0.losesSaves = 1 }
        session.model.change(session.model.holds[0].id) { $0.x = 0.42 }
        await session.save()
        session.model.discard()
        session.tools?.startSplit(session.model.holds[0].id)

        #expect(await editing.readAfterDiscard())
        #expect(editing.session === session && session.model.needsReading)

        session.tools?.cancel()
        await editing.readAfterDiscard()
        #expect(editing.session !== session)
    }
}
