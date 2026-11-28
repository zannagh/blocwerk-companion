import Foundation
import Observation

/// Another member's profile page: loads it and reloads when the window or the grouping changes. Both are kept here,
/// so they never write onto either account.
@MainActor
@Observable
final class MemberProfileViewModel {
    static let windows = [14, 30, 60, 90, 180, 365]
    static let groupings = ["Day", "Week", "Month"]

    private(set) var state = ActivityLoadState<UserProfile?>.loading
    private(set) var windowDays = 90
    private(set) var groupBy = "Week"
    private(set) var chartSpan = 5

    private let userId: UUID

    init(userId: UUID) {
        self.userId = userId
    }

    var profile: UserProfile? {
        if case .loaded(let profile) = state {
            return profile
        }
        return nil
    }

    var chartData: ProgressionChartData? {
        profile.map { ProgressionChartData(progression: $0.progression, gradeSpan: chartSpan) }
    }

    func load(from service: (any ProfileService)?) async {
        guard let service else {
            state = .failed("Sign in to see this profile.")
            return
        }
        do {
            state = .loaded(try await service.member(userId, windowDays: windowDays, groupBy: groupBy))
        } catch is CancellationError {
            return
        } catch {
            state = .failed(ProfileViewModel.message(for: error))
        }
    }

    func setWindow(_ days: Int, from service: (any ProfileService)?) async {
        windowDays = days
        await load(from: service)
    }

    func setGroupBy(_ grouping: String, from service: (any ProfileService)?) async {
        groupBy = grouping
        await load(from: service)
    }

    func widenChart(by step: Int) {
        chartSpan = min(max(chartSpan + step, ProgressionChartData.spanRange.lowerBound), ProgressionChartData.spanRange.upperBound)
    }
}
