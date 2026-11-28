import Foundation

/// What a feed event asks of the app. Documents are small and named by their sha, so the app refetches them instead
/// of applying events (the port plan's question 5); this only says which.
struct FeedFollowUp: OptionSet, Hashable, Sendable {
    let rawValue: Int

    /// The wall's docs index, and through it every document whose sha changed.
    static let refetchIndex = FeedFollowUp(rawValue: 1)
    /// The reader's marks.
    static let refetchMine = FeedFollowUp(rawValue: 2)
    /// Events may be missing: everything.
    static let resync: FeedFollowUp = [.refetchIndex, .refetchMine]

    private static let mineKinds: Set<String> = ["tick.mine", "favorite.changed", "project.changed", "rating.mine"]
    private static let resyncKinds: Set<String> = ["resync", "wall.resync", "ticks.resync", "user.resync"]
    /// Kinds that change nothing the wall pages show.
    private static let ignoredKinds: Set<String> = ["user.profile", "walls.changed", "access.revoked"]

    /// The follow-up of an event kind, as the offline client's store decides it: the mine kinds refetch the marks,
    /// the resync kinds everything, a boulder change both, every other wall kind the index.
    static func of(kind: String) -> FeedFollowUp {
        if resyncKinds.contains(kind) {
            return .resync
        }
        if mineKinds.contains(kind) {
            return .refetchMine
        }
        if ignoredKinds.contains(kind) {
            return []
        }
        if kind == "boulder.changed" || kind == "boulder.deleted" {
            return [.refetchIndex, .refetchMine]
        }
        return .refetchIndex
    }
}
