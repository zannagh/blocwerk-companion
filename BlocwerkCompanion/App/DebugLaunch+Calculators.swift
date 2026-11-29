import Foundation

extension DebugLaunch {
    /// `-bwCalculate YES` calculates the opened calculator at once and leaves the inputs out, so a screenshot shows the
    /// result; `-bwVolumeMode pyramid|byAngle|diamond|roof` picks the volume, `-bwWedgeLower YES` turns the lower portion on.
    static var calculates: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwCalculate")
        #else
        false
        #endif
    }

    /// `-bwHideStats YES` leaves the summary tiles out of a calculator's result; `-bwHideStats all` also the diagram, so
    /// a screenshot shows the cutting plan.
    static var hidesStats: Bool {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwHideStats") != nil
        #else
        false
        #endif
    }

    static var hidesDiagram: Bool {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwHideStats") == "all"
        #else
        false
        #endif
    }

    static var volumeMode: VolumeMode? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwVolumeMode").flatMap(VolumeMode.init(rawValue:))
        #else
        nil
        #endif
    }

    static var wedgeLower: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwWedgeLower")
        #else
        false
        #endif
    }
}
