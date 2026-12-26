import Foundation

/// The boulders that hung in a gym on one day, by section.
struct GymDay: Codable, Equatable, Sendable {
    let day: CalendarDay
    let sections: [GymDaySection]

    var boulders: [GymDayBoulder] { sections.flatMap(\.boulders) }
}
