import Foundation

/// An open section with what stands there now.
struct VisitorGymSection: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let gymId: UUID
    let name: String
    let boulders: [VisitorGymBoulder]
    var nextReset: CalendarDay? = nil
}
