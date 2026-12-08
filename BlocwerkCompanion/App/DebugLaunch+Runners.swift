import Foundation

extension DebugLaunch {
    /// `-bwOpenRunners YES`: the wall settings' 3D runners card opens unfolded.
    static var opensRunners: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwOpenRunners")
        #else
        false
        #endif
    }
}
