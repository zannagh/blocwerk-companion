import Foundation

extension DebugLaunch {
    /// `-bwDemoWall <instance>`: the Walls tab asks this instance for its demo wall and shows it while signed out.
    static var demoInstance: URL? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwDemoWall").flatMap(InstanceURL.parse)
        #else
        nil
        #endif
    }
}
