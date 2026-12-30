import Foundation

/// One boulder and where it is: a link to it names no section.
struct VisitorGymBoulderAnswer: Codable, Equatable, Sendable {
    let gymId: UUID
    let sectionId: UUID
    let sectionName: String
    let boulder: VisitorGymBoulder
    var nextReset: CalendarDay? = nil
}
