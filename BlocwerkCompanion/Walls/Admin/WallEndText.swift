import Foundation

/// What ending one's part in a wall is called: "Delete wall" for its owner, "Leave wall" for everyone else.
enum WallEndText {
    static func title(isOwner: Bool) -> String {
        isOwner ? "Delete wall" : "Leave wall"
    }

    /// Nil while the wall's settings are being read. When they cannot be read, the page says why.
    static func title(_ settings: WallSettings?, readerId: UUID?, hasFailed: Bool) -> String? {
        guard let settings else {
            return hasFailed ? title(isOwner: false) : nil
        }
        return title(isOwner: settings.isOwned(by: readerId))
    }
}
