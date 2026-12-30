import Foundation

extension DebugLaunch {
    /// `-bwTrainingSample YES` (by its card on the Tools page, or `-bwOpenTool wall-training`): Wall Training with one sample project, no server.
    static var trainingSample: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwTrainingSample")
        #else
        false
        #endif
    }

    /// `-bwTrainingNotice YES`: with the sample, the notice before the first use is still to read.
    static var trainingNotice: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwTrainingNotice")
        #else
        false
        #endif
    }
}
