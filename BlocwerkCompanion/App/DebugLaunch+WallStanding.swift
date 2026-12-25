import Foundation

/// Debug launch argument for the wall page's standing lines.
extension DebugLaunch {
    /// `-bwWallStanding photo|photoFailed|received|processing|model|updateFailed|scanFailed|scanAgain`, with `-bwWallFixtures YES`.
    static var wallStanding: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwWallStanding")
        #else
        nil
        #endif
    }
}
