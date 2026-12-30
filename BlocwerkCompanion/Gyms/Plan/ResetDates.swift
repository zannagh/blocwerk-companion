import Foundation

/// The day set for one or several sections, as `PUT /api/v1/gyms/{g}/setting-plan` takes it.
struct ResetDates: Encodable, Equatable, Sendable {
    let sectionIds: [UUID]
    let day: CalendarDay
    /// Nil for the gym's usual time.
    var finishBy: ClockTime? = nil
    /// Sent only when somebody chose it, or the gym has none yet.
    var timeZone: String? = nil
}
