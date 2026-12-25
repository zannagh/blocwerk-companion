import Foundation

/// Debug launch arguments for a panel update that failed.
extension DebugLaunch {
    /// `-bwUpdateFails YES`: the sample wall's panel update failed, and so does one sent from its panel photos.
    static var updateFails: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwUpdateFails")
        #else
        false
        #endif
    }

    static let updateFailure = "The photo of the right panel is too blurred to find its holds."

    /// Whether the sample update that failed was to start the wall over.
    nonisolated(unsafe) static var failedStartOver = false

    #if DEBUG
    /// Whether the sample's failed update was put away.
    nonisolated(unsafe) static var isFailedUpdateAway = false
    #endif
}
