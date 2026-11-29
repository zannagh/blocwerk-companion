import Foundation

/// Whether a wall has a 3D view, as the web's `Wall3DViewStatus` says it.
enum View3DStatus: String, Codable, Sendable {
    case ok = "Ok"
    case noGeometry = "NoGeometry"
    case invalidGeometry = "InvalidGeometry"
    case underMaintenance = "UnderMaintenance"

    /// Any other answer reads as "no 3D view", so a newer server's status never offers a broken button.
    init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = View3DStatus(rawValue: raw) ?? .noGeometry
    }

    /// The web page's words for a wall it cannot show.
    var message: String {
        switch self {
        case .ok: "The wall's 3D view."
        case .noGeometry: "This wall has no measured 3D model yet."
        case .invalidGeometry: "This wall's 3D model could not be read."
        case .underMaintenance: "This wall is currently being updated. Please check back in a little while."
        }
    }
}
