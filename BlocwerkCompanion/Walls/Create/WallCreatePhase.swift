import Foundation

/// Where a "Create Wall" attempt is.
enum WallCreatePhase: Equatable, Sendable {
    case editing
    case creating
    /// The wall exists; its photo is on its way.
    case sendingPhoto(UUID)
    /// The wall exists. `photoProblem` says why the photo was not sent, if it was not.
    case created(UUID, photoProblem: String?)

    var isBusy: Bool {
        switch self {
        case .creating, .sendingPhoto: true
        case .editing, .created: false
        }
    }
}
