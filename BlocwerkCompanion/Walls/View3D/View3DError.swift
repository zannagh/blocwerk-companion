import Foundation

/// Why the 3D view could not open.
enum View3DError: Error, Equatable, LocalizedError {
    case unavailable(View3DStatus)
    case offline
    case refused(String)

    var errorDescription: String? {
        switch self {
        case .unavailable(let status): status.message
        case .offline: "The 3D view needs a connection to the instance."
        case .refused(let message): message
        }
    }
}
