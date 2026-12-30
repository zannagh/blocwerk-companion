import Foundation

/// One open section in a gym's setting plan.
struct SectionPlan: Codable, Equatable, Identifiable, Sendable {
    let sectionId: UUID
    let name: String
    /// The day of the next reset.
    var day: CalendarDay? = nil
    /// The finishing time of this date alone; nil for the gym's usual one.
    var ownFinishBy: ClockTime? = nil
    let finishBy: ClockTime
    /// How many boulders the plan archived today that are still archived.
    var resetToday = 0
    /// How many stand there.
    var boulders = 0
    /// A day to take while there is none; only for who runs the gym.
    var suggestion: ResetSuggestion? = nil

    var id: UUID { sectionId }

    var isBeingSet: Bool { resetToday > 0 }
}
