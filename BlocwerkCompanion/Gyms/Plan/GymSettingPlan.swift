import Foundation

/// A gym's setting plan as `GET /api/v1/gyms/{g}/setting-plan` sends it (contract 1.6.0).
struct GymSettingPlan: Codable, Equatable, Sendable {
    /// Nil while no date was ever set.
    var timeZoneId: String? = nil
    let usualFinishBy: ClockTime
    /// The reader runs the gym and may change the plan.
    let runs: Bool
    /// The day on the gym's clock.
    let today: CalendarDay
    /// The open sections, by name.
    let sections: [SectionPlan]

    /// The sections with something to tell, the soonest first; those being set today lead.
    var coming: [SectionPlan] {
        sections.filter { $0.day != nil || $0.isBeingSet }
            .enumerated()
            .sorted { (first, second) in
                let (a, b) = (first.element.isBeingSet ? today : first.element.day, second.element.isBeingSet ? today : second.element.day)
                return a == b ? first.offset < second.offset : (a ?? today) < (b ?? today)
            }
            .map(\.element)
    }

    func section(_ id: UUID) -> SectionPlan? {
        sections.first { $0.sectionId == id }
    }
}
