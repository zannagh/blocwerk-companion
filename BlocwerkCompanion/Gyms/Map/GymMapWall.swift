import Foundation

/// A wall line, open; it may end where it began.
struct GymMapWall: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let points: [GymMapPoint]
    var thickness = GymMapThickness.normal
}

extension GymMapWall {
    /// A thickness that is left out or not known is normal.
    init(from decoder: any Decoder) throws {
        let from = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try from.decode(UUID.self, forKey: .id), points: try from.decode([GymMapPoint].self, forKey: .points),
            thickness: (try? from.decode(GymMapThickness.self, forKey: .thickness)) ?? .normal)
    }
}
