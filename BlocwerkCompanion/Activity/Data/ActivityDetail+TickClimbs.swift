import Foundation

/// "Tick climbs": an activity with a length and nothing ticked takes its climbs afterwards, in the same activity.
extension ActivityDetail {
    /// The instance's `offersTickClimbs` when it says; else its own rule from the fields we have: a length and no boulders,
    /// hangboard or pull-ups.
    var canTickClimbs: Bool {
        offersTickClimbs?.value ?? (durationMinutes > 0 && isEmpty)
    }

    /// Not offered again while this activity is the one the open logging session adds to.
    func canTickClimbs(whileLogging session: ClimbingSession?) -> Bool {
        canTickClimbs && session?.activityId != id
    }

    /// The length the past session takes: what the instance allows, 10 to 720 minutes (as `PastSessionModel.allowed`).
    var tickClimbsMinutes: Int {
        min(max(durationMinutes, 10), 720)
    }
}
