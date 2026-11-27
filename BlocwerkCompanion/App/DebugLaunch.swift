import Foundation

/// Debug builds only: launch arguments that open a screen directly, for headless screenshots.
/// `-bwInitialTab walls|activity|tools|profile`, `-bwOpenTool wall-scan`, `-bwOpenSettings YES`.
enum DebugLaunch {
    static var tab: AppTab? {
        #if DEBUG
        let wanted = UserDefaults.standard.string(forKey: "bwInitialTab")
        return AppTab.allCases.first { $0.title.lowercased() == wanted }
        #else
        nil
        #endif
    }

    static var tool: AppTool? {
        #if DEBUG
        let wanted = UserDefaults.standard.string(forKey: "bwOpenTool")
        return AppTool.allCases.first { $0.rawValue == wanted }
        #else
        nil
        #endif
    }

    static var opensSettings: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwOpenSettings")
        #else
        false
        #endif
    }
}
