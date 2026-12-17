import Foundation
import Synchronization
@testable import Blocwerk

/// A moderation service whose report and block wait until the test lets them answer, so the test can switch accounts
/// while a request is out.
final class SlowModeration: ModerationService {
    private let fails: Bool
    private let state = Mutex<(started: Bool, release: CheckedContinuation<Void, Never>?)>((false, nil))

    init(fails: Bool = false) {
        self.fails = fails
    }

    /// Returns once a request is waiting.
    func started() async {
        while !state.withLock({ $0.started && $0.release != nil }) {
            await Task.yield()
        }
    }

    func finish() {
        let release = state.withLock { current -> CheckedContinuation<Void, Never>? in
            defer { current.release = nil }
            return current.release
        }
        release?.resume()
    }

    private func hold() async throws {
        await withCheckedContinuation { continuation in
            state.withLock { $0 = (true, continuation) }
        }
        if fails {
            throw APIError.rejected(message: "No.")
        }
    }

    func report(_ target: ReportTarget, reason: ReportReason, note: String) async throws {
        try await hold()
    }

    func blocks() async throws -> [BlockedPerson] {
        []
    }

    func block(_ userId: UUID) async throws -> BlockedPerson {
        try await hold()
        return BlockedPerson(userId: userId, name: "Alex", blockedAt: .now)
    }

    func unblock(_ userId: UUID) async throws {}
}
