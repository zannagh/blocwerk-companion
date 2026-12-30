import CoreGraphics
import Foundation
import Observation

/// The piece of the map a boulder's place is tapped on, while it is added or changed. The place itself is in the form.
@MainActor
@Observable
final class SectionSpotModel {
    let map: SectionMapModel
    private(set) var section: SectionBoulders?

    /// The boulder that is changed; nil for a new one.
    private let boulderId: UUID?
    private let service: any GymService

    init(gymId: UUID, sectionId: UUID, boulderId: UUID? = nil, service: any GymService) {
        map = SectionMapModel(gymId: gymId, sectionId: sectionId, service: service)
        self.boulderId = boulderId
        self.service = service
    }

    /// Reads the map, and the section where the form has not. Without either no place is asked for: the rest of the form
    /// works on.
    func load(for known: SectionBoulders? = nil) async {
        if let known {
            section = known
        } else if let found = try? await service.boulders(of: map.sectionId, in: map.gymId, archived: false) {
            section = found
        }
        await map.load(for: section)
    }

    /// The section's other boulders, for orientation.
    func others(and added: [SectionBoulder]) -> [SectionBoulder] {
        let known = section?.boulders ?? []
        let new = added.filter { boulder in !known.contains { $0.id == boulder.id } }
        return (known + new).filter { $0.id != boulderId }
    }

    /// Where a tap on the picture is; nil outside the section.
    func place(at point: CGPoint) -> GymMapPoint? {
        let at = map.viewport.floor(point)
        return inside(GymMapPoint(x: at.x, y: at.y))
    }

    /// One outside the section as it is drawn now counts as none.
    func inside(_ place: GymMapPoint?) -> GymMapPoint? {
        guard let place, let ring = map.spot?.ring, GymMapGeometry.contains(ring, place.cg) else {
            return nil
        }
        return place
    }
}
