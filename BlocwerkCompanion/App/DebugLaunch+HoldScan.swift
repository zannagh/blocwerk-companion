import Foundation

/// The hold scan where it cannot run: `-bwHoldScan YES` shows its entry in the simulator. With
/// `-bwProfileFixtures YES -bwProfileAdmin YES` the person is an administrator.
extension DebugLaunch {
    static var showsHoldScan: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwHoldScan")
        #else
        false
        #endif
    }

    static var profileIsAdmin: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwProfileAdmin")
        #else
        false
        #endif
    }
}
