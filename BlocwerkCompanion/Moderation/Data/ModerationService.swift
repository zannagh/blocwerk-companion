import Foundation

/// Reports and the reader's block list on one instance (`HTTPModerationService`) or as samples
/// (`FixtureModerationService`). Every call needs a connection: nothing here is queued.
protocol ModerationService: Sendable {
    /// Files a report; the instance answers the open one when the reader reported the same thing before.
    func report(_ target: ReportTarget, reason: ReportReason, note: String) async throws

    /// The people the reader blocked, newest first.
    func blocks() async throws -> [BlockedPerson]

    /// Blocks a person; blocking again keeps the first block.
    func block(_ userId: UUID) async throws -> BlockedPerson

    /// Lifts a block; lifting none is fine.
    func unblock(_ userId: UUID) async throws
}
