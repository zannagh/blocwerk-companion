import Foundation

/// How far the read of a day's boulders is.
enum PastBouldersState: Equatable {
    /// Before the first read, and from an instance that has none to give.
    case nothing
    case reading
    case failed
    case read(GymDay)
}
