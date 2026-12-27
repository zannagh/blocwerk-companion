import Foundation

/// The screens of "Log a past session". From a gym's own page the place is known: `times`, then it opens.
enum PastStep: Equatable, Sendable {
    /// 1: the day and the length.
    case times
    /// 2: "Where did you climb?"
    case place
    /// 3: the gym, or
    case gym
    /// 3: the home wall.
    case wall
    /// Today's single form: an older instance, or grades only.
    case classic
}
