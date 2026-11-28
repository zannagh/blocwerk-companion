import Foundation

/// Sends one mark write to the instance.
protocol MarkWriter: Sendable {
    func send(_ mark: QueuedMark) async -> MarkOutcome
}
