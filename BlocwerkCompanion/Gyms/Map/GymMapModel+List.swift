import Foundation

/// The page with all sections of the gym.
extension GymMapModel {
    /// Floor by floor, the latest set first, then those on no floor.
    var listed: [GymMapListed] {
        let floors = floors.map { GymMapListed(id: $0.id.uuidString, name: $0.name, sections: sections(on: $0)) }
        return (floors + [GymMapListed(id: "none", name: "Not on the map", sections: offMap)]).filter { !$0.sections.isEmpty }
    }

    /// "10 sections", or filtered "12 boulders match".
    var listTitle: String {
        if filter.isSet {
            return matching == 1 ? "1 boulder matches" : "\(SectionSet.count(matching)) match"
        }
        return sections.count == 1 ? "1 section" : "\(sections.count) sections"
    }
}
