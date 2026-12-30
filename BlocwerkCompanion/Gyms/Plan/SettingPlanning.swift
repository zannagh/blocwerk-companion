import Foundation

/// A gym's setting plan: who reads the gym reads it, who runs it changes it. A refusal is thrown in the instance's words.
protocol SettingPlanning: Sendable {
    /// Nil from an instance without the plan (before contract 1.6.0), and for a gym the reader does not read.
    func settingPlan(of gymId: UUID) async throws -> GymSettingPlan?
    /// The other sections whose date a new time zone would have put in the past: theirs was taken off.
    func setResetDates(_ dates: ResetDates, in gymId: UUID) async throws -> [UUID]
    func clearResetDates(of sectionIds: [UUID], in gymId: UUID) async throws
    /// Nil for the default.
    func setUsualFinish(_ time: ClockTime?, in gymId: UUID) async throws
}
