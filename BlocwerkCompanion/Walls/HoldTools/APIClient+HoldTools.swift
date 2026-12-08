import Foundation

/// The hold editor's merge and split tools (`/api/v1/walls/{w}/holds/…`), with their undo. A refusal keeps its words.
extension APIClient {
    static func holdToolPath(_ wallId: UUID, _ rest: String) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/holds/\(rest)"
    }

    func previewMerge(_ wallId: UUID, first: UUID, second: UUID) async throws -> HoldMergePreview {
        try await worded("POST", Self.holdToolPath(wallId, "merge/preview"), body: HoldPairRequest(first: first, second: second))
    }

    /// Merges `removed` into `kept`.
    func merge(_ wallId: UUID, kept: UUID, removed: UUID) async throws -> HoldToolResult {
        try await worded("POST", Self.holdToolPath(wallId, "merge"), body: HoldPairRequest(first: kept, second: removed))
    }

    func previewSplit(_ wallId: UUID, holdId: UUID, stroke: [NormalizedPoint]) async throws -> HoldSplitPreview {
        try await worded("POST", Self.holdToolPath(wallId, "\(WallPaths.id(holdId))/split/preview"), body: HoldSplitRequest(stroke: stroke))
    }

    func split(_ wallId: UUID, holdId: UUID, _ request: HoldSplitRequest) async throws -> HoldToolResult {
        try await worded("POST", Self.holdToolPath(wallId, "\(WallPaths.id(holdId))/split"), body: request)
    }

    func undoHoldTool(_ wallId: UUID, batchId: UUID) async throws -> HoldToolUndo {
        try await worded("POST", Self.holdToolPath(wallId, "tools/\(WallPaths.id(batchId))/undo"))
    }
}
