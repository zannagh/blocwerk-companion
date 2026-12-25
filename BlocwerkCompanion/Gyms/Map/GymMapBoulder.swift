import Foundation

/// A boulder standing in an open section, as the map knows it.
struct GymMapBoulder: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    let sectionId: UUID
    let name: String
    let grade: String?
    let holdColor: String?
    let setOn: CalendarDay?
    /// Nil without a dot; it can lie outside its section as that is drawn now.
    let place: GymMapPoint?
}
