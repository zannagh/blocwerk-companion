import CoreGraphics
import Foundation

/// One floor in its own units: x to the right, y down, 0,0 at the top left.
struct GymMapFloor: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let width: Double
    let height: Double
    let outline: [GymMapPoint]?
    let walls: [GymMapWall]
    let sections: [GymMapArea]
    let labels: [GymMapLabel]
    var climbing: [GymMapZone] = []
    var mats: [GymMapZone] = []
    var stairs: [GymMapStairs] = []

    /// Whether there is anything to draw of it.
    var isDrawn: Bool {
        outline != nil || sections.contains { $0.points != nil }
    }

    /// What "the whole floor" shows.
    var bounds: CGRect {
        outline.map { GymMapGeometry.box($0.map(\.cg)) } ?? CGRect(x: 0, y: 0, width: width, height: height)
    }
}

extension GymMapFloor {
    /// What was added to the map later may be missing or odd, and then is left out; the rest has to be there.
    init(from decoder: any Decoder) throws {
        let from = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try from.decode(UUID.self, forKey: .id), name: try from.decode(String.self, forKey: .name),
            width: try from.decode(Double.self, forKey: .width), height: try from.decode(Double.self, forKey: .height),
            outline: try from.decodeIfPresent([GymMapPoint].self, forKey: .outline),
            walls: try from.decode([GymMapWall].self, forKey: .walls),
            sections: try from.decode([GymMapArea].self, forKey: .sections),
            labels: try from.decode([GymMapLabel].self, forKey: .labels),
            climbing: from.readable(.climbing), mats: from.readable(.mats), stairs: from.readable(.stairs))
    }
}
