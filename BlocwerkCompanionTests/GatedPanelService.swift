import Foundation
@testable import Blocwerk

/// A panel update that stops at `begin` until the test lets it go on.
actor GatedPanelService: PanelUpdateService {
    let inner: StubPanelUpdateService
    private var waiting: CheckedContinuation<Void, Never>?
    private var arrived: CheckedContinuation<Void, Never>?

    init(inner: StubPanelUpdateService) {
        self.inner = inner
    }

    /// Returns once `begin` was called.
    func reached() async {
        if waiting == nil {
            await withCheckedContinuation { arrived = $0 }
        }
    }

    func open() {
        waiting?.resume()
        waiting = nil
    }

    func begin(_ wallId: UUID) async throws -> PanelUpdateRun {
        await withCheckedContinuation { continuation in
            waiting = continuation
            arrived?.resume()
            arrived = nil
        }
        return try await inner.begin(wallId)
    }

    func run(_ wallId: UUID, runId: UUID) async throws -> PanelUpdateRun {
        try await inner.run(wallId, runId: runId)
    }

    func upload(runId: UUID, name: String, jpeg: Data) async throws -> PanelFileAnswer {
        try await inner.upload(runId: runId, name: name, jpeg: jpeg)
    }

    func sort(_ wallId: UUID, runId: UUID) async throws {
        try await inner.sort(wallId, runId: runId)
    }

    func start(_ wallId: UUID, runId: UUID, _ request: PanelStartRequest) async throws {
        try await inner.start(wallId, runId: runId, request)
    }
}
