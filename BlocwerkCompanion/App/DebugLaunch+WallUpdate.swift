import Foundation

extension DebugLaunch {
    /// `-bwUpdateDone YES` with `-bwWallFixtures YES`: the sample's wall update is applied and put boulders in the archive.
    static var updateIsDone: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwUpdateDone")
        #else
        false
        #endif
    }
}
