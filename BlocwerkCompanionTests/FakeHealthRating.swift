import Foundation
@testable import Blocwerk

/// An effort rating this app wrote, related to one version of a workout. HealthKit keeps it when that workout goes.
struct FakeHealthRating: Hashable, Sendable {
    let sync: HealthSyncID
    let workout: UUID
    let effort: Int
}
