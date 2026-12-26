import Foundation

extension DebugLaunch {
    /// `-bwTabSamples visitorgyms`: the gyms a signed-out visitor sees, from the samples.
    static var sampleVisitorGymAPI: VisitorGymAPI? {
        #if DEBUG
        tabSamples?.contains("visitorgyms") == true
            ? VisitorGymAPI(instance: FixturePublicProtocol.origin, session: FixtureVisitorGymProtocol.session()) : nil
        #else
        nil
        #endif
    }
}
