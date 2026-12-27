import Foundation

/// A boulder picked for a past session, and how it went.
struct PastPick: Equatable, Sendable {
    let boulder: GymDayBoulder
    let type: AscentType
}
