import Foundation

/// Where the merge and split tools send their calls: a wall's hold routes, or a training photo's.
struct HoldToolSource {
    var previewMerge: @MainActor (_ first: UUID, _ second: UUID) async throws -> HoldMergePreview
    var merge: @MainActor (_ kept: UUID, _ removed: UUID) async throws -> HoldToolResult
    var previewSplit: @MainActor (_ holdId: UUID, _ stroke: [NormalizedPoint]) async throws -> HoldSplitPreview
    var split: @MainActor (_ holdId: UUID, _ request: HoldSplitRequest) async throws -> HoldToolResult
    var undo: @MainActor (_ batchId: UUID) async throws -> HoldToolUndo
    /// Whether boulders use the holds: without, the sentences leave them out.
    var hasBoulders = true
    /// What is said when a call failed with no word from the instance.
    var unknownFailure = "Something went wrong and the change may not have been made. Reload the wall to see the holds as they are."

    static func wall(_ wallId: UUID, _ client: APIClient) -> HoldToolSource {
        HoldToolSource(
            previewMerge: { first, second in try await client.previewMerge(wallId, first: first, second: second) },
            merge: { kept, removed in try await client.merge(wallId, kept: kept, removed: removed) },
            previewSplit: { holdId, stroke in try await client.previewSplit(wallId, holdId: holdId, stroke: stroke) },
            split: { holdId, request in try await client.split(wallId, holdId: holdId, request) },
            undo: { batchId in try await client.undoHoldTool(wallId, batchId: batchId) })
    }
}
