import Foundation
@testable import Blocwerk

/// A moderation service whose every call is refused with "No.".
struct FailingModeration: ModerationService {
    func report(_ target: ReportTarget, reason: ReportReason, note: String) async throws {
        throw APIError.rejected(message: "No.")
    }

    func blocks() async throws -> [BlockedPerson] {
        throw APIError.rejected(message: "No.")
    }

    func block(_ userId: UUID) async throws -> BlockedPerson {
        throw APIError.rejected(message: "No.")
    }

    func unblock(_ userId: UUID) async throws {
        throw APIError.rejected(message: "No.")
    }
}
