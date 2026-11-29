import Foundation

/// Debug launch arguments for the boulder actions over the fixtures.
extension DebugLaunch {
    /// `-bwProposalSample YES`: the stub starts with an open proposal of 7A on every boulder.
    static var proposalSample: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwProposalSample")
        #else
        false
        #endif
    }
}
