import Foundation

/// One runner as the wall card shows it (the server's `GpuRunnerInfo`). Never carries the key.
struct RunnerInfo: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let ownerName: String
    let isMine: Bool
    let sharedWithOtherWalls: Bool
    let servesThisWall: Bool
    let isOnline: Bool
    var isRevoked = false
    let keyPrefix: String
    let lastSeenAt: Date?
    let capabilities: RunnerCapabilities
    var currentJob: RunnerCurrentJob?
    let wallCount: Int
    var approvedForThisWall = false

    /// Another admin's shared runner that does not serve this wall: this wall's admin approves it.
    var mayBeApproved: Bool {
        !isMine && !isRevoked && !servesThisWall && sharedWithOtherWalls
    }
}
