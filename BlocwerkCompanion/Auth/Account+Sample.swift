import Foundation

#if DEBUG
extension Account {
    /// The account debug screenshots show.
    static let sample = Account(
        id: UUID(uuidString: "00000000-0000-0000-0000-00000000B10C") ?? UUID(),
        displayName: "Alex Climber",
        email: "alex@example.com",
        avatarUrl: nil,
        keyName: "iPhone: Alex's iPhone")
}
#endif
