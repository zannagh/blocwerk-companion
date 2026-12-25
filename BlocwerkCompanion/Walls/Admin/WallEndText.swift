import Foundation

/// What ending one's part in a wall is called: "Delete wall" for its owner, "Leave wall" for everyone else.
enum WallEndText {
    static let leave = "Leave wall"
    static let delete = "Delete wall"

    /// Nil while the wall's settings are being read. When they cannot be read, the page behind the row says why.
    static func title(_ settings: WallSettings?, readerId: UUID?, hasFailed: Bool) -> String? {
        guard let settings else {
            return hasFailed ? leave : nil
        }
        return settings.isOwned(by: readerId) ? delete : leave
    }
}
