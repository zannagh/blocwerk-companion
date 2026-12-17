import Foundation
import Synchronization
@testable import Blocwerk

/// A wall moderation service whose first report list waits until the test releases it, so a later list can answer
/// first; remove and dismiss are refused, as when another admin already handled the report.
final class GatedWallModeration: WallModerationService {
    private let first: [WallReport]
    private let later: [WallReport]
    private let state = Mutex<(calls: Int, held: CheckedContinuation<Void, Never>?)>((0, nil))

    init(first: [WallReport], later: [WallReport]) {
        self.first = first
        self.later = later
    }

    /// Returns once the first list is waiting.
    func firstIsWaiting() async {
        while state.withLock({ $0.held == nil }) {
            await Task.yield()
        }
    }

    func releaseFirst() {
        state.withLock { current in
            current.held?.resume()
            current.held = nil
        }
    }

    func reports(wallId: UUID, openOnly: Bool) async throws -> [WallReport] {
        let call = state.withLock { current -> Int in
            current.calls += 1
            return current.calls
        }
        guard call == 1 else {
            return later
        }
        await withCheckedContinuation { continuation in
            state.withLock { $0.held = continuation }
        }
        return first
    }

    func dismiss(wallId: UUID, reportId: UUID) async throws -> WallReport {
        throw APIError.rejected(message: "Report not found")
    }

    func remove(wallId: UUID, reportId: UUID) async throws -> WallReport {
        throw APIError.rejected(message: "Report not found")
    }

    func deleteComment(wallId: UUID, commentId: UUID) async throws {}
}
