import Foundation

/// The samples take every change and forget it.
extension FixtureGymService {
    func similar(grade: String?, levelId: UUID?, holdColor: String, in sectionId: UUID, of gymId: UUID) async throws -> [SectionBoulder] {
        Self.now.filter { $0.holdColor == holdColor }
    }

    func add(_ boulder: SectionBoulderInput, to sectionId: UUID, in gymId: UUID) async throws -> SectionBoulder {
        SectionBoulder(
            id: UUID(), name: boulder.name ?? SectionColor.name(boulder.holdColor), grade: boulder.grade, holdColor: boulder.holdColor,
            setOn: boulder.setOn, rule: boulder.rule, isTakenDown: false, myBest: nil, place: boulder.place)
    }

    func change(_ boulderId: UUID, in gymId: UUID, to boulder: SectionBoulderInput) async throws {}

    func setArchived(_ boulderId: UUID, in gymId: UUID, archived: Bool) async throws {}

    func bringBackAll(with boulderId: UUID, in gymId: UUID) async throws -> SectionBringBack {
        SectionBringBack(broughtBack: 3, left: 0)
    }

    func closedSections(of gymId: UUID) async throws -> [SectionName]? {
        [Self.closed]
    }

    func addSection(_ name: String, to gymId: UUID) async throws -> SectionName {
        SectionName(id: UUID(), name: name)
    }

    func rename(_ sectionId: UUID, in gymId: UUID, to name: String) async throws {}

    func setClosed(_ sectionId: UUID, in gymId: UUID, closed: Bool) async throws {}

    func reset(_ sectionId: UUID, in gymId: UUID) async throws {}

    func undoReset(_ reset: SectionLastReset, of sectionId: UUID, in gymId: UUID) async throws -> SectionBringBack {
        SectionBringBack(broughtBack: reset.boulders, left: 0)
    }
}
