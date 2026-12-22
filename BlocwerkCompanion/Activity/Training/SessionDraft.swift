import Foundation

/// The sets of a session that was logged but not saved.
protocol SessionDraft: Codable, Sendable {
    static var kind: TrainingKind { get }
    /// Tells sessions apart; the instance takes each one once.
    var clientRequestId: UUID { get }
}

extension HangboardDraft: SessionDraft {
    static let kind = TrainingKind.hangboard
}

extension PullupDraft: SessionDraft {
    static let kind = TrainingKind.pullups
}
