import Foundation

extension VisitorGymBoulder {
    var sectionBoulder: SectionBoulder {
        SectionBoulder(
            id: id, name: name, grade: grade, holdColor: holdColor, setOn: setOn, rule: rule, isTakenDown: false,
            myBest: nil, place: place, level: level)
    }

    func mapBoulder(in sectionId: UUID) -> GymMapBoulder {
        GymMapBoulder(
            id: id, sectionId: sectionId, name: name, grade: grade, holdColor: holdColor, setOn: setOn, place: place,
            level: level)
    }
}
