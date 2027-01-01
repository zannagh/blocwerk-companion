import Foundation

enum ScanLinkText {
    /// The server takes no more.
    static let mostBytes = 5 * 1_048_576
    static let tooLarge = "This model is too large to send."
    static let noWalls = "Linking needs a wall whose holds you may edit."
    static let replacedSince = "Somebody linked another shape there since. Nothing was removed on the website."

    static func warning(wall: String) -> String {
        "Everyone who can see \(wall) will see this 3D shape. Bits of the wall may show on it."
    }

    static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.status(403): "You may not edit this wall's holds."
        case APIError.status(404): "The wall or the product is no longer there."
        case APIError.status(413): tooLarge
        case APIError.unauthorized: "This device was signed out. Sign in again."
        case let scan as HoldScanError: scan.localizedDescription
        default: "The instance could not be reached."
        }
    }
}
