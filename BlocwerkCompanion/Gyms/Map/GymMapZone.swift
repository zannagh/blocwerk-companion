import Foundation

/// A closed shape of a floor beside its sections: a mat or a climbing wall.
struct GymMapZone: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let points: [GymMapPoint]
}
