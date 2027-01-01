import Foundation

enum ScanLinkText {
    /// The server takes no more.
    static let mostBytes = 5 * 1_048_576
    static let tooLarge = "This model is too large to send."
    static let noWalls = "Linking needs a wall whose holds you may edit."
    static let replacedSince = "Somebody linked another shape there since. Nothing was removed on the website."
    static let unanswered = "The answer did not come. The shape may have arrived: look at the hold on the website, "
        + "or link it again."
    static let unreachable = "The website could not be reached."

    static func warning(wall: String) -> String {
        "Everyone who can see \(wall) will see this 3D shape. An administrator can share it with all walls. "
            + "Bits of the wall may show on it."
    }

    static func stillThere(_ old: HoldScanLink, isHere: Bool) -> String {
        let place = "The old shape is still on \(old.productName) on \(old.wallName)"
        return isHere ? "\(place)." : "\(place) (\(old.host)). Switch to that Blocwerk server to remove it."
    }

    /// What deleting a scan leaves on the website; nil for one that sent nothing.
    static func staysAfterDelete(_ record: HoldScanRecord) -> String? {
        if record.link != nil {
            return "The shape stays on the website. To take it off, tap Unlink first."
        }
        return record.oldLinks == nil ? nil : "A shape stays on the website. To take it off, tap Remove it first."
    }

    static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.unauthorized: "This device was signed out. Sign in again."
        case APIError.rateLimited: message(status: 429)
        case APIError.status(let code): message(status: code)
        case is ScanLinkSending.Unanswered: unanswered
        case is DecodingError: "The website's answer could not be read."
        case let scan as HoldScanError: scan.localizedDescription
        default: unreachable
        }
    }

    /// Why a shape was not taken off: the link stays.
    static func removal(_ error: any Error) -> String {
        if case APIError.status(404) = error {
            return "This wall or product cannot be reached from your account. The link is kept."
        }
        return "\(message(for: error)) The link is kept."
    }

    private static func message(status: Int) -> String {
        switch status {
        case 403: "You may not edit this wall's holds."
        case 404: "The wall or the product is no longer there."
        case 409: "The wall changed at the same time. Try again."
        case 413: tooLarge
        case 422: "The website does not take this model."
        case 429: "Too many tries. Wait a little, then try again."
        case 500...: "The website had a problem. Try again later."
        default: "The website refused it (\(status))."
        }
    }
}
