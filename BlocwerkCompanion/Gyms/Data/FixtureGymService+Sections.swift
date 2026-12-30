import Foundation

/// The sections of the first sample gym; the second has none.
extension FixtureGymService {
    static let slab = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!
    private static let cave = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e002")!

    static let closed = SectionName(id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e003")!, name: "Old barn")

    func sections(of gymId: UUID) async throws -> [GymSection]? {
        guard gymId == Self.gymId else {
            return []
        }
        if Self.showsMap {
            return Self.mapSections
        }
        return [
            GymSection(
                id: Self.cave, name: "Cave", boulderCount: 0, lastSet: nil, holdColors: []),
            GymSection(
                id: Self.slab, name: "Slab left of the entrance", boulderCount: Self.now.count, lastSet: Self.now[0].setOn,
                holdColors: SectionFilter.colors(of: Self.now), nextReset: Self.sampleReset(1)),
        ]
    }

    func boulders(of sectionId: UUID, in gymId: UUID, archived: Bool) async throws -> SectionBoulders? {
        if Self.showsMap, let found = Self.mapSection(sectionId) {
            return found
        }
        let isSlab = sectionId == Self.slab
        let isTeam = DebugLaunch.sectionRole == "team"
        return SectionBoulders(
            id: sectionId, name: isSlab ? "Slab left of the entrance" : sectionId == Self.closed.id ? Self.closed.name : "Cave",
            isClosed: sectionId == Self.closed.id, hasArchive: isSlab,
            boulders: isSlab ? (archived ? Array(Self.now.suffix(2)) : Self.now).map(Self.tagged) : [],
            mayAdd: DebugLaunch.sectionRole.map { _ in sectionId != Self.closed.id }, mayManage: DebugLaunch.sectionRole.map { $0 == "team" },
            lastReset: isTeam && isSlab ? SectionLastReset(at: "2026-12-20T09:30:00.123456+00:00", boulders: 12) : nil)
    }

    /// The samples of `-bwDisputes`.
    func gradeDisputes(of sectionId: UUID, in gymId: UUID) async throws -> [GradeDispute]? {
        DebugLaunch.disputesSample
    }

    static let now: [SectionBoulder] = {
        let first = CalendarDay.today().adding(days: -4)
        return [
            boulder(1, "Yellow", "5+", "yellow", first, best: .flash),
            boulder(2, "Left arete", "6B", "blue", first, rule: "Without the arete", best: .send),
            boulder(3, "Black", "6C+", "black", first, best: .attempt),
            boulder(4, "The long traverse under the roof", "7A", SectionColor.several, first.adding(days: -28)),
            boulder(5, "Red", "6A", "red", first.adding(days: -28)),
            boulder(6, "Project", nil, "green", nil),
        ]
    }()

    private static func boulder(
        _ number: Int, _ name: String, _ grade: String?, _ color: String, _ day: CalendarDay?, rule: String? = nil,
        best: AscentType? = nil
    ) -> SectionBoulder {
        SectionBoulder(
            id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000f00\(number)")!, name: name, grade: grade, holdColor: color,
            setOn: day, rule: rule, isTakenDown: false, myBest: best)
    }
}
