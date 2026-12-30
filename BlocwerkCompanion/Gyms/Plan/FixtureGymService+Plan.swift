import Foundation

/// The sample gym's setting plan, for screenshots: one section reset this morning, one with a date, one with none.
extension FixtureGymService {
    func settingPlan(of gymId: UUID) async throws -> GymSettingPlan? {
        guard gymId == Self.gymId, let sections = try await sections(of: gymId) else {
            return nil
        }
        let today = CalendarDay.today()
        let usual = ClockTime(hour: 18, minute: 0)
        let team = DebugLaunch.sectionRole == "team"
        return GymSettingPlan(
            timeZoneId: "Europe/Berlin", usualFinishBy: usual, runs: team, today: today,
            sections: sections.enumerated().map { index, section in
                SectionPlan(
                    sectionId: section.id, name: section.name, day: index % 3 == 1 ? today.adding(days: 7) : nil,
                    finishBy: usual, resetToday: index % 3 == 0 ? 12 : 0, boulders: section.boulderCount,
                    suggestion: team && index % 3 != 1 ? ResetSuggestion(day: today.adding(days: 42), weeks: 6) : nil)
            })
    }
}
