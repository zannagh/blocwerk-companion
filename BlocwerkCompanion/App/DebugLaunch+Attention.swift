import Foundation

extension DebugLaunch {
    /// `-bwAttention full|empty|many|old`: invented entries of "Needs your attention", for a signed-in fixture profile.
    static var attentionSample: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwAttention")
        #else
        nil
        #endif
    }

    /// `-bwOpenAttention YES`: the Profile opens on that page.
    static var opensAttention: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwOpenAttention")
        #else
        false
        #endif
    }
}
