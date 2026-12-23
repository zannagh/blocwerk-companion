import CoreGraphics
import Foundation

/// Debug launch arguments for the panel viewer's magnifier and full screen.
extension DebugLaunch {
    /// `-bwHeat YES`: the wall photo opens with the usage heat and its counts on.
    static var showsHeat: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwHeat")
        #else
        false
        #endif
    }

    /// `-bwLensAt 0.4,0.5`: the boulder photo's magnifier shown at that point of the photo.
    static var lensAt: CGPoint? {
        #if DEBUG
        let parts = (UserDefaults.standard.string(forKey: "bwLensAt") ?? "").split(separator: ",").compactMap { Double($0) }
        return parts.count == 2 ? CGPoint(x: parts[0], y: parts[1]) : nil
        #else
        nil
        #endif
    }

    /// `-bwLensOnWall YES`: `-bwLensAt` shows the magnifier on the wall's page too.
    static var lensOnWall: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwLensOnWall")
        #else
        false
        #endif
    }

    /// `-bwLensAgainAt 0.4,0.5`: 10 s after opening, the magnifier closes and, 2 s later, opens again there.
    static var lensAgainAt: CGPoint? {
        #if DEBUG
        let parts = (UserDefaults.standard.string(forKey: "bwLensAgainAt") ?? "").split(separator: ",").compactMap { Double($0) }
        return parts.count == 2 ? CGPoint(x: parts[0], y: parts[1]) : nil
        #else
        nil
        #endif
    }

    /// `-bwFullScreen YES`: the boulder photo opens full screen.
    static var opensFullScreen: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwFullScreen")
        #else
        false
        #endif
    }
}
