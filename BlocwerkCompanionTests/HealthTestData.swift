import Foundation
@testable import Blocwerk

enum HealthTestData {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// Minutes before `now`.
    static func ago(_ minutes: Double) -> Date {
        now.addingTimeInterval(-minutes * 60)
    }

    static func activity(
        from: Double, to: Double, source: String = "LiveSession", typed: Bool = false, gym: Bool = false,
        effort: Int? = nil, effortSource: String? = nil
    ) -> HealthSyncActivity {
        HealthSyncActivity(
            id: UUID(), revision: 1, startedAt: ago(from), lastEventAt: ago(to), start: ago(from), end: ago(to),
            timeSource: source, durationIsManual: typed, gymImport: gym, effort: effort, effortSource: effortSource)
    }

    static func workout(from: Double, to: Double, effort: Int? = nil) -> HealthWorkout {
        HealthWorkout(id: UUID(), start: ago(from), end: ago(to), effort: effort)
    }
}
