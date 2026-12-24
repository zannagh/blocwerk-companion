import Foundation
import Observation

/// The effort statistics under the progression, read with it, and the yes to count ratings from Apple Health. Its own
/// failures stay here: the rest of the Activity page does not depend on it.
@MainActor
@Observable
final class EffortStatisticsModel {
    /// Nil until read, after a failed read, and from an instance without the route.
    private(set) var statistics: EffortStatistics?
    private(set) var hasFailed = false
    private(set) var isSaving = false
    private(set) var saveFailed = false

    private let service: any ActivityService
    /// Counts the reads: an answer for an older one is dropped.
    private var request = 0

    init(service: any ActivityService) {
        self.service = service
    }

    func read() async {
        request += 1
        let current = request
        do {
            let found = try await service.effortStatistics()
            if current == request {
                (statistics, hasFailed) = (found, false)
            }
        } catch {
            if current == request, !Task.isCancelled {
                (statistics, hasFailed) = (nil, true)
            }
        }
    }

    /// Only for the tap on "Yes, count them".
    func countHealthRatings() async {
        guard !isSaving else {
            return
        }
        isSaving = true
        saveFailed = false
        defer { isSaving = false }
        do {
            try await service.countHealthRatings()
        } catch APIError.status(409) {
            // Apple Health was switched off elsewhere meanwhile: the read below shows that.
        } catch {
            saveFailed = true
            return
        }
        await read()
    }
}
