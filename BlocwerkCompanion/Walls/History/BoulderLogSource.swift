import Foundation

/// A source that can list everyone's goes on a boulder. Nil means it cannot (an older server, not a member).
protocol BoulderLogSource: Sendable {
    func boulderLog(wallId: UUID, boulderId: UUID) async -> [BoulderLogEntry]?
}
