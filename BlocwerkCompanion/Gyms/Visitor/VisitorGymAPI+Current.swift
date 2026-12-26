import Foundation

extension VisitorGymAPI {
    /// The active instance's, or the samples of a debug build.
    static func current(_ instance: URL?) -> VisitorGymAPI? {
        DebugLaunch.sampleVisitorGymAPI ?? instance.map { VisitorGymAPI(instance: $0) }
    }
}
