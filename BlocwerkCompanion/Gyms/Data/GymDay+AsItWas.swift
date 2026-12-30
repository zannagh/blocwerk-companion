import Foundation

/// The gym as it was on a day: what the page, the map and a section show while a past session of that day is open.
extension GymDay {
    /// The open sections with that day's count, latest set and colours; one where nothing hung is empty.
    func sections(from now: [GymSection]) -> [GymSection] {
        let then = Dictionary(sections.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return now.map { section in
            guard let hung = then[section.id]?.boulders, !hung.isEmpty else {
                return GymSection(id: section.id, name: section.name, boulderCount: 0, lastSet: nil, holdColors: [])
            }
            return GymSection(
                id: section.id, name: section.name, boulderCount: hung.count, lastSet: hung.compactMap(\.setOn).max(),
                holdColors: SectionColor.keys.filter { key in hung.contains { $0.holdColor == key } })
        }
    }

    /// The boulders as the map draws them, with the styles of those that still hang.
    func mapBoulders(tags: [UUID: SectionTags?]) -> [GymMapBoulder] {
        sections.flatMap { section in
            section.boulders.map {
                GymMapBoulder(
                    id: $0.id, sectionId: section.id, name: $0.name, grade: $0.grade, holdColor: $0.holdColor,
                    setOn: $0.setOn, place: $0.place, myBest: $0.loggedThatDay, tags: tags[$0.id] ?? nil, level: $0.level)
            }
        }
    }

    /// A section's page as it was: the boulders that hung, the latest set first. Nothing stood there before, so no archive.
    func section(_ id: UUID, named now: SectionBoulders) -> SectionBoulders {
        let hung = (sections.first { $0.id == id }?.boulders ?? [])
            .map { $0.onMap(best: $0.loggedThatDay) }
            .sorted { ($0.setOn ?? .distantPast) > ($1.setOn ?? .distantPast) }
        return SectionBoulders(
            id: now.id, name: now.name, isClosed: now.isClosed, hasArchive: false, boulders: hung)
    }
}

extension CalendarDay {
    fileprivate static let distantPast = CalendarDay(year: 0, month: 1, day: 1)
}
