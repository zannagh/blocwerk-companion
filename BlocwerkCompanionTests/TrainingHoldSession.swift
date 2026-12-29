import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A training photo of three labels open in the hold editor, on an instance whose merge, split and undo are faked.
@MainActor
struct TrainingHoldSession {
    let service = FakeWallTrainingService()
    let id = UUID()

    struct Faults {
        var refusing: APIError?
        var preview: APIError?
        var readFails = false
        var undoRefusal: String?
        var undoError: APIError?
        /// Holds the merge and the undo until released.
        var gate: AsyncGate?
    }

    /// Merge, split and undo as the instance does them: the labels change and the stamp goes up.
    func routes(_ faults: Faults = Faults()) -> TrainingHoldRoutes {
        let service = service, id = id
        let before = Mutex<[TrainingLabelHold]>([])
        let change: @Sendable (Int, @Sendable (inout [TrainingLabelHold]) -> Void) -> Int = { stamp, edit in
            service.state.withLock { state in
                before.withLock { $0 = state.labels[id]?.holds ?? [] }
                edit(&state.labels[id]!.holds)
                state.labels[id]?.stamp = stamp + 1
                state.failsDrafts = faults.readFails
                return stamp + 1
            }
        }
        return TrainingHoldRoutes(
            previewMerge: { first, _ in
                if let preview = faults.preview {
                    throw preview
                }
                return HoldMergePreview(
                    suggestedKeptId: first, outline: HoldToolOutline(outer: [], holes: []), bridged: false, boulders: [:],
                    bouldersOnBoth: 0)
            },
            merge: { kept, removed, stamp in
                await faults.gate?.wait()
                if let refusing = faults.refusing {
                    throw refusing
                }
                let next = change(stamp) { $0.removeAll { $0.id == removed } }
                return try Self.result(kept: kept, other: removed, stamp: next)
            },
            previewSplit: { _, _ in throw CancellationError() },
            split: { holdId, _, stamp in
                let part = TrainingLabelHold.added(x: 0.9, y: 0.9)
                let next = change(stamp) { $0.append(part) }
                return try Self.result(kept: holdId, other: part.id, stamp: next)
            },
            undo: { _ in
                await faults.gate?.wait()
                if let failure = faults.undoError {
                    throw failure
                }
                if let refusal = faults.undoRefusal {
                    return TrainingToolUndo(reverted: false, error: refusal, stamp: nil)
                }
                let next = service.state.withLock { state in
                    state.labels[id]?.holds = before.withLock { $0 }
                    state.labels[id]?.stamp += 1
                    return state.labels[id]?.stamp
                }
                return TrainingToolUndo(reverted: true, error: nil, stamp: next)
            })
    }

    private nonisolated static func result(kept: UUID, other: UUID, stamp: Int) throws -> TrainingToolResult {
        let json = #"""
            {"batchId":"\#(UUID().uuidString)","keptHoldId":"\#(kept.uuidString)","otherHoldId":"\#(other.uuidString)",
            "movedBoulders":0,"flaggedForReview":0,"stamp":\#(stamp)}
            """#
        return try JSONDecoder().decode(TrainingToolResult.self, from: Data(json.utf8))
    }

    func open(_ routes: TrainingHoldRoutes?) async -> TrainingHoldEditing {
        service.state.withLock { state in
            state.labels[id] = FakeLabels.detected(3)
            state.holdRoutes = routes
        }
        let editing = TrainingHoldEditing(projectId: id, service: service, store: UserDefaults(suiteName: UUID().uuidString)!)
        await editing.open()
        await editing.toolsAnswer?.value
        return editing
    }

    /// Joins the second hold into the first, as the panel does it.
    static func join(_ editing: TrainingHoldEditing) async throws -> Bool {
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

    /// The menu's and the panel's Undo.
    static func undo(_ session: HoldEditorSession) async {
        if await session.tools?.undo() == true {
            await session.toolMadeChange()
        }
    }
}
