import Foundation

/// Merge, split and their undo on one training photo. A merge and a split say the stamp of the labels they change.
struct TrainingHoldRoutes: Sendable {
    var previewMerge: @Sendable (_ first: UUID, _ second: UUID) async throws -> HoldMergePreview
    var merge: @Sendable (_ kept: UUID, _ removed: UUID, _ stamp: Int) async throws -> TrainingToolResult
    var previewSplit: @Sendable (_ holdId: UUID, _ stroke: [NormalizedPoint]) async throws -> HoldSplitPreview
    var split: @Sendable (_ holdId: UUID, _ stroke: [NormalizedPoint], _ stamp: Int) async throws -> TrainingToolResult
    var undo: @Sendable (_ batchId: UUID) async throws -> TrainingToolUndo
}
