import Foundation

/// The mark on everything the app writes to Health: `blocwerk:<instance>:<activity id>`. The instance is a hash, as in
/// the app's caches, so no address is stored in Health.
struct HealthSyncID: Hashable, Sendable {
    static let mark = "blocwerk:"

    let instance: String
    let activity: UUID

    var text: String { "\(Self.mark)\(instance):\(activity.uuidString.lowercased())" }

    init(instance: String, activity: UUID) {
        self.instance = instance
        self.activity = activity
    }

    /// nil for anything Blocwerk did not write.
    init?(_ text: String) {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 3, Self.isMarked(text), let activity = UUID(uuidString: String(parts[2])) else {
            return nil
        }
        self.init(instance: String(parts[1]), activity: activity)
    }

    /// Whether Blocwerk wrote the object with this sync identifier, in whichever of its builds.
    static func isMarked(_ text: String?) -> Bool {
        text?.hasPrefix(mark) ?? false
    }
}
