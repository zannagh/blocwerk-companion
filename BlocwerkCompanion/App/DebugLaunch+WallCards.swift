import Foundation

/// Debug launch arguments for the wall cards over the fixtures.
extension DebugLaunch {
    /// `-bwLookOverSample YES`: the stub's wall has a look-over waiting.
    static var lookOverSample: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwLookOverSample")
        #else
        false
        #endif
    }

    /// `-bwLookOverUnchecked <n>`: that look-over is a first scan's, with n holds nobody has checked.
    static var lookOverUnchecked: Int? {
        lookOverNumber("bwLookOverUnchecked")
    }

    /// `-bwLookOverOpen <n>`: its open findings.
    static var lookOverOpen: Int? {
        lookOverNumber("bwLookOverOpen")
    }

    /// `-bwLookOverMember YES`: the reader may not look over the wall.
    static var lookOverAsMember: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwLookOverMember")
        #else
        false
        #endif
    }

    private static func lookOverNumber(_ key: String) -> Int? {
        #if DEBUG
        UserDefaults.standard.string(forKey: key).flatMap(Int.init)
        #else
        nil
        #endif
    }

    /// `-bwMaintenanceSample YES`: the stub's wall settings say update mode, for a reader who is not an admin.
    static var maintenanceSample: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwMaintenanceSample")
        #else
        false
        #endif
    }

    /// `-bwLookOverGroups YES`: the look-over's group actions open over the wall.
    static var opensLookOverGroups: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwLookOverGroups")
        #else
        false
        #endif
    }
}
