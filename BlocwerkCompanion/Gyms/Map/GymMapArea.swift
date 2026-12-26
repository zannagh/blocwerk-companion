import Foundation

/// Where a section lies on a floor. Without points it is listed and not drawn.
struct GymMapArea: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let points: [GymMapPoint]?
}
