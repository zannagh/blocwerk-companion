import Foundation

/// The instance's panel update. Nothing it does changes the wall: the update waits for a confirm on the website.
protocol PanelUpdateService: Sendable {
    /// Opens a run, or answers the one that is open.
    func begin(_ wallId: UUID) async throws -> PanelUpdateRun
    func run(_ wallId: UUID, runId: UUID) async throws -> PanelUpdateRun
    func upload(runId: UUID, name: String, jpeg: Data) async throws -> PanelFileAnswer
    func sort(_ wallId: UUID, runId: UUID) async throws
    func start(_ wallId: UUID, runId: UUID, _ request: PanelStartRequest) async throws
}
