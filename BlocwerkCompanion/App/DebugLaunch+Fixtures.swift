import Foundation

extension DebugLaunch {
    /// `-bwFixtureDir <path>`: the wall fixtures from a folder of `bwfx-*` files instead of the app's own.
    static var fixtureBundle: Bundle {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwFixtureDir").flatMap(Bundle.init(path:)) ?? .main
        #else
        .main
        #endif
    }

    /// `-bwPanelZoom <zoom>`: panel photos open zoomed in this far (the scan zoom's screenshots).
    static var panelZoom: CGFloat {
        #if DEBUG
        CGFloat(max(UserDefaults.standard.double(forKey: "bwPanelZoom"), 1))
        #else
        1
        #endif
    }

    /// `-bwPanelColumn <col>`: panel photos open on the panel of this column.
    static var panelColumn: Int? {
        #if DEBUG
        UserDefaults.standard.object(forKey: "bwPanelColumn") == nil ? nil : UserDefaults.standard.integer(forKey: "bwPanelColumn")
        #else
        nil
        #endif
    }

    /// `-bwLensTilt <up>,<right>`: the 3D magnifier opens tilted this far (radians).
    static var lensTilt: SIMD2<Double>? {
        #if DEBUG
        let parts = UserDefaults.standard.string(forKey: "bwLensTilt")?.split(separator: ",").compactMap { Double($0) }
        return parts.flatMap { $0.count == 2 ? SIMD2($0[0], $0[1]) : nil }
        #else
        nil
        #endif
    }
}
