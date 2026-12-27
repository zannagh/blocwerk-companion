import SwiftUI

extension DebugLaunch {
    /// `-bwPageAt <0…1>`: the boulder page or the list opens this far down (`-bwScrollToBottom YES`: at its end).
    static var pageAnchor: UnitPoint? {
        #if DEBUG
        let down = UserDefaults.standard.double(forKey: "bwPageAt")
        return scrollsToBottom ? .bottom : down > 0 ? UnitPoint(x: 0.5, y: down) : nil
        #else
        nil
        #endif
    }

    /// `-bwAverage 3.5`: the average stars of the gyms' sample boulder; 4.2 without it.
    static var averageSample: Double {
        #if DEBUG
        let average = UserDefaults.standard.double(forKey: "bwAverage")
        return average > 0 ? average : 4.2
        #else
        4.2
        #endif
    }

    /// `-bwSectionRole climber|team`: the gyms' sample takes changes to its sections, from a climber or from the gym's team.
    static var sectionRole: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwSectionRole")
        #else
        nil
        #endif
    }

    /// `-bwStyles YES`: the gyms' sample boulders have styles and hold types.
    static var showsStyles: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwStyles")
        #else
        false
        #endif
    }

    /// `-bwGradeVotes climber|ask|setter`: the fixtures' instance has grade votes (see `StubGradeVoteService`).
    static var gradeVoteSample: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwGradeVotes")
        #else
        nil
        #endif
    }
}
