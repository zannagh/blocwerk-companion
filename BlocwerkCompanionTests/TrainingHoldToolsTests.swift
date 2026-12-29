import Foundation
import Testing
@testable import Blocwerk

/// Joining two labels in the hold editor: the labels held always belong to the stamp held, or count as old.
@MainActor
struct TrainingHoldToolsTests {
    private let service = FakeWallTrainingService()
    private let id = UUID()

    /// Merge as the instance does it: the second hold goes and the stamp goes up. `refusing` answers instead.
    private func routes(refusing: APIError? = nil, readFails: Bool = false) -> TrainingHoldRoutes {
        let service = service, id = id
        return TrainingHoldRoutes(
            previewMerge: { first, _ in
                HoldMergePreview(
                    suggestedKeptId: first, outline: HoldToolOutline(outer: [], holes: []), bridged: false, boulders: [:],
                    bouldersOnBoth: 0)
            },
            merge: { kept, removed, stamp in
                if let refusing {
                    throw refusing
                }
                let next = service.state.withLock { state in
                    state.labels[id]?.holds.removeAll { $0.id == removed }
                    state.labels[id]?.stamp = stamp + 1
                    state.failsDrafts = readFails
                    return stamp + 1
                }
                return try Self.result(kept: kept, other: removed, stamp: next)
            },
            previewSplit: { _, _ in throw CancellationError() },
            split: { _, _, _ in throw CancellationError() },
            undo: { _ in TrainingToolUndo(reverted: false, error: "saved since", stamp: nil) })
    }

    private nonisolated static func result(kept: UUID, other: UUID, stamp: Int) throws -> TrainingToolResult {
        let json = #"""
            {"batchId":"\#(UUID().uuidString)","keptHoldId":"\#(kept.uuidString)","otherHoldId":"\#(other.uuidString)",
            "movedBoulders":0,"flaggedForReview":0,"stamp":\#(stamp)}
            """#
        return try JSONDecoder().decode(TrainingToolResult.self, from: Data(json.utf8))
    }

    private func open(_ routes: TrainingHoldRoutes?) async throws -> TrainingHoldEditing {
        service.state.withLock { state in
            state.labels[id] = FakeLabels.detected(3)
            state.holdRoutes = routes
        }
        let editing = TrainingHoldEditing(projectId: id, service: service, store: UserDefaults(suiteName: UUID().uuidString)!)
        await editing.open()
        return editing
    }

    /// Joins the second hold into the first, as the panel does it.
    private func join(_ editing: TrainingHoldEditing) async throws -> Bool {
        let session = try #require(editing.session)
        let tools = try #require(session.tools)
        let ids = session.model.holds.map(\.id)
        tools.startMerge(ids[0])
        await tools.pickSecond(ids[1])
        let joined = await tools.merge(keeping: ids[0])
        if joined {
            await session.toolMadeChange()
        }
        return joined
    }

    @Test func joiningIsOfferedOnlyWhereTheInstanceHasIt() async throws {
        let without = try await open(nil)
        #expect(without.session?.tools == nil && without.session?.model.offers == .labels)
        let with = try await open(routes())
        #expect(with.session?.tools != nil && with.session?.model.offers.joins == true)
        #expect(with.session?.model.takesDirections == false)
    }

    @Test func aJoinTakesTheNewStampWithTheLabelsOfIt() async throws {
        let editing = try await open(routes())
        #expect(try await join(editing))
        #expect(editing.holder?.stamp == 2 && editing.holder?.holds.count == 2 && editing.holder?.isStale == false)
        #expect(editing.session?.model.holds.count == 2 && editing.session?.tools?.message == "Holds joined.")
    }

    @Test func aJoinWhoseLabelsCannotBeReadLeavesThemOld() async throws {
        let editing = try await open(routes(readFails: true))
        #expect(try await join(editing))
        #expect(editing.holder?.stamp == 1 && editing.holder?.isStale == true)
    }

    @Test func labelsSavedMeanwhileRefuseTheJoin() async throws {
        let refusal = APIError.rejected(message: "These labels were saved meanwhile from another page. Load the newest labels first.")
        let editing = try await open(routes(refusing: refusal))
        #expect(try await join(editing) == false)
        #expect(editing.holder?.isStale == true && editing.session?.tools?.message == TrainingText.savedMeanwhile)
    }

    @Test func aJoinWithNoAnswerMayHaveArrived() async throws {
        let editing = try await open(routes(refusing: .status(502)))
        #expect(try await join(editing) == false)
        #expect(editing.holder?.isStale == true && editing.session?.tools?.message?.contains("Load the newest labels") == true)
    }
}
