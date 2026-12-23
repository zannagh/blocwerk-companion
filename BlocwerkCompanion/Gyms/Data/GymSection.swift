import Foundation

/// A part of a gym with the boulders the gym set there. It is no wall and has no photo.
struct GymSection: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let boulderCount: Int
    /// The latest day one of them was set.
    let lastSet: CalendarDay?
    /// The colours there (`SectionColor`), in the order of the palette.
    let holdColors: [String]
}
