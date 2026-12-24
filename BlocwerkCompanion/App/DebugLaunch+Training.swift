import Foundation

extension DebugLaunch {
    /// `-bwTrainingSample YES` (with `-bwOpenTool wall-training`): Wall Training with one sample project, no server.
    static var trainingSample: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwTrainingSample")
        #else
        false
        #endif
    }
}
