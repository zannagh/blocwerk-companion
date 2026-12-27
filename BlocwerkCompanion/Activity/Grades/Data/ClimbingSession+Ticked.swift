import Foundation

extension ClimbingSession {
    /// "What you ticked": the boulders of the session's own activity when the instance names it, else those of the
    /// session's day. Nil when the read failed, so what is shown stays; an activity that is not there yet is none ticked.
    func ticked(using service: any ActivityService, zone: TimeZone) async -> [BoulderAttemptSummary]? {
        if let activityId {
            do {
                return try await service.activity(activityId)?.boulders ?? []
            } catch {
                return nil
            }
        }
        return try? await service.day(.today(now: startedAt, in: zone))?.boulders
    }
}
