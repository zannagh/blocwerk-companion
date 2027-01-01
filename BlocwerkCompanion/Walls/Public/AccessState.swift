import Foundation

/// Where the reader stands with a wall, and what its admins would see of them (servers from app API 1.28.0).
struct AccessState: Equatable, Sendable {
    let phase: AccessPhase
    var account: RequesterAccount? = nil
}
