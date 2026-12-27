import Foundation

/// The sample gym's boulders on a day, under `-bwTabSamples gyms,map`.
extension FixtureGymService {
    func day(_ day: CalendarDay, of gymId: UUID) async throws -> GymDay? {
        guard Self.showsMap, gymId == Self.gymId else {
            return nil
        }
        return GymDay(day: day, sections: Self.daySections(on: day))
    }

    /// The first section hangs on any day, the others from their set day on.
    private static func daySections(on day: CalendarDay) -> [GymDaySection] {
        mapSections.enumerated().compactMap { index, section in
            var boulders = mapBoulders.filter { $0.sectionId == section.id && (index == 0 || ($0.setOn.map { $0 <= day } ?? true)) }
                .enumerated().map { number, boulder in
                    GymDayBoulder(
                        id: boulder.id, name: boulder.name, grade: boulder.grade, holdColor: boulder.holdColor,
                        setOn: boulder.setOn, place: boulder.place, isGone: false,
                        loggedThatDay: index == 0 && number == 1 ? .send : nil)
                }
            if index == 0 {
                boulders.append(GymDayBoulder(
                    id: UUID(uuidString: "6b1b0c2e-2222-4a6f-9c11-000000dd0099")!, name: "Old slab", grade: "6A",
                    holdColor: "black", setOn: nil, place: GymMapPoint(x: 12.5, y: 2.2), isGone: true))
            }
            return boulders.isEmpty ? nil : GymDaySection(id: section.id, name: section.name, boulders: boulders)
        }
    }
}
