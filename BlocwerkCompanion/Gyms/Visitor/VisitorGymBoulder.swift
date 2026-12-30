import Foundation

/// A boulder with all a visitor is told of it.
struct VisitorGymBoulder: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let grade: String?
    let holdColor: String?
    let setOn: CalendarDay?
    let rule: String?
    let place: GymMapPoint?
    /// The gym's word only; an older instance sends neither.
    var styles: [String]? = nil
    var holdTypes: [String]? = nil
    /// Its level in a gym with its own grades; see `BoulderLevel`.
    var level: BoulderLevel? = nil
}
