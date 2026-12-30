import Foundation

extension DebugLaunch {
    /// `-bwPullSuggestions YES`: a model suggests pull directions for the fixtures' holds, and their instance can end them.
    static var hasPullSuggestions: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwPullSuggestions")
        #else
        false
        #endif
    }

    /// The holds with made-up suggestions: of eight, one keeps a direction of its own, one's cannot be told, two are guesses.
    static func suggestingPulls(for holds: [PanelHold]) -> [PanelHold] {
        guard hasPullSuggestions else {
            return holds
        }
        return holds.enumerated().map { index, hold in
            var hold = hold
            hold.pull = index % 8 == 0 ? DocumentPoint(dx: 0, dy: hold.radius * 2) : nil
            if hold.pull == nil {
                let certainty = index % 8 == 5 ? 1.0 : index % 8 == 2 || index % 8 == 6 ? 4 : 12
                hold.proposedPull = ProposedPull(dx: [-0.02, 0, 0.02, 0.01][index % 4], dy: 0.04, certainty: certainty)
            }
            return hold
        }
    }
}
