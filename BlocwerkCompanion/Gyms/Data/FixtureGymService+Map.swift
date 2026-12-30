import Foundation

/// The first sample gym's map, under `-bwTabSamples gyms,map`: two floors after the approved pictures.
extension FixtureGymService {
    static var showsMap: Bool { DebugLaunch.tabSamples?.contains("map") == true }

    private static let groundFloor = id("f1", 1)

    /// Name, days since the latest set, boulders, shape, whether it is on the upper floor.
    private static let parts: [(name: String, days: Int, count: Int, shape: [Double]?, isUp: Bool)] = [
        ("Sawtooth", 2, 6, [1, 1, 14, 1, 14, 5.4, 11, 4.6, 6, 8, 1, 6.6], false),
        ("Comp wall on the far side of the training area", 9, 5, [14, 1, 25, 1, 25, 14, 19.5, 14, 19.5, 7, 14, 5.4], false),
        ("Mushroom", 5, 5, [10.3, 12.6, 14.6, 11.8, 16.8, 15.5, 15.2, 20, 11, 20.6, 9, 16.5], false),
        ("Arete", 40, 3, [1, 6.6, 3, 7.2, 3, 20, 1, 20], false),
        ("Training board", 27, 2, nil, false),
        ("Cave", 1, 3, [12, 1, 25, 1, 25, 9, 17, 9, 12, 5.5], true),
        ("Kids' corner", 70, 2, nil, true),
    ]

    static var mapSections: [GymSection] {
        parts.indices.map { index in
            let boulders = standing(index)
            return GymSection(
                id: id("e1", index), name: parts[index].name, boulderCount: boulders.count, lastSet: boulders.first?.setOn,
                holdColors: SectionFilter.colors(of: boulders), nextReset: sampleReset(index))
        }
    }

    static var mapStanding: [SectionBoulder] {
        parts.indices.flatMap(standing)
    }

    static func mapSection(_ sectionId: UUID) -> SectionBoulders? {
        guard let index = parts.indices.first(where: { id("e1", $0) == sectionId }) else {
            return nil
        }
        return SectionBoulders(
            id: sectionId, name: parts[index].name, isClosed: false, hasArchive: false,
            boulders: standing(index).map(tagged), mayAdd: DebugLaunch.sectionRole.map { _ in true },
            mayManage: DebugLaunch.sectionRole.map { $0 == "team" })
    }

    func map(of gymId: UUID) async throws -> GymMapResponse? {
        guard Self.showsMap, gymId == Self.gymId else {
            return nil
        }
        return GymMapResponse(map: Self.mapDocument, boulders: Self.mapBoulders)
    }

    static var mapDocument: GymMapDocument {
        GymMapDocument(floors: [
            floor(groundFloor, "Ground floor", isUp: false, outline: [1, 1, 25, 1, 25, 33, 9, 33, 9, 29, 1, 29]),
            floor(id("f1", 2), "Upstairs", isUp: true, outline: [1, 1, 25, 1, 25, 23, 1, 23]),
        ])
    }

    private static func id(_ kind: String, _ number: Int) -> UUID {
        UUID(uuidString: "6b1b0c2e-2222-4a6f-9c11-000000\(kind)\(String(format: "%04d", number))")!
    }

    private static func points(_ flat: [Double]) -> [GymMapPoint] {
        stride(from: 0, to: flat.count, by: 2).map { GymMapPoint(x: flat[$0], y: flat[$0 + 1]) }
    }

    private static func floor(_ floorId: UUID, _ name: String, isUp: Bool, outline: [Double]) -> GymMapFloor {
        let areas = parts.indices.filter { parts[$0].isUp == isUp && parts[$0].name != "Training board" }.map {
            GymMapArea(id: id("e1", $0), name: parts[$0].name, points: parts[$0].shape.map(points))
        }
        let walls = isUp ? [[19, 16, 19, 23]] : [[17, 21, 25, 21], [17, 21, 17, 26], [17, 29, 17, 33]]
        let words: [(String, Double, Double)] = isUp
            ? [("Stretching", 12, 13), ("Stairs", 22, 19)] : [("Entrance", 12.5, 31), ("Bar", 21, 24), ("Changing", 21, 30)]
        let thick: [GymMapThickness] = isUp ? [.normal] : [.thick, .normal, .thin]
        return GymMapFloor(
            id: floorId, name: name, width: 26, height: isUp ? 24 : 34, outline: points(outline),
            walls: walls.enumerated().map {
                GymMapWall(id: id("a1", $0.offset), points: points($0.element.map(Double.init)), thickness: thick[$0.offset])
            },
            sections: areas,
            labels: words.enumerated().map { GymMapLabel(id: id("a2", $0.offset), text: $0.element.0, x: $0.element.1, y: $0.element.2) },
            climbing: isUp ? [] : zones("a3", climbing), mats: isUp ? [] : zones("a4", mats),
            stairs: (isUp ? [(22, 19, 3, 4, 0)] : [(5, 24, 3, 5, 0), (14.5, 25, 2.4, 4.4, 30)]).enumerated().map {
                let (x, y, width, height, turn): (Double, Double, Double, Double, Double) = $0.element
                return GymMapStairs(id: id("a5", $0.offset), x: x, y: y, width: width, height: height, turn: turn)
            })
    }

    /// Along the lower edge of the Sawtooth and the right one of the Comp wall.
    private static let climbing: [[Double]] = [
        [1, 5.4, 6, 6.8, 11, 3.4, 14, 4.2, 14, 5.4, 11, 4.6, 6, 8, 1, 6.6], [23.4, 1, 25, 1, 25, 14, 23.4, 14],
    ]
    private static let mats: [[Double]] = [[4, 8.8, 9.6, 8.2, 13, 7, 13, 10.8, 4, 11.4], [17.8, 14.8, 24.6, 14.8, 24.6, 19.6, 17.8, 19.6]]

    private static func zones(_ kind: String, _ shapes: [[Double]]) -> [GymMapZone] {
        shapes.enumerated().map { GymMapZone(id: id(kind, $0.offset), points: points($0.element)) }
    }

    /// The colours and grades go round; the first of a section is its latest.
    private static func standing(_ index: Int) -> [SectionBoulder] {
        let colors = ["red", "blue", "green", "yellow", "salmon", "white", SectionColor.several]
        let grades = ["5+", "6A", "6B", "6C", "7A"]
        let latest = CalendarDay.today().adding(days: -parts[index].days)
        return (0..<parts[index].count).map { number in
            let color = colors[(index + number) % colors.count]
            return SectionBoulder(
                id: id("d\(index)", number), name: SectionColor.name(color), grade: grades[(index * 2 + number) % grades.count],
                holdColor: color, setOn: latest, rule: nil, isTakenDown: false, myBest: number == 1 ? .send : number == 2 ? .flash : nil)
        }
    }

    /// As a visitor is told of them: where they hang, without the reader's logs and styles.
    static var visitorMapBoulders: [GymMapBoulder] {
        mapBoulders.map {
            GymMapBoulder(
                id: $0.id, sectionId: $0.sectionId, name: $0.name, grade: $0.grade, holdColor: $0.holdColor,
                setOn: $0.setOn, place: $0.place)
        }
    }

    /// Spread over each shape. The second of the Mushroom lies outside it, as after a map that was drawn anew.
    static var mapBoulders: [GymMapBoulder] {
        parts.indices.flatMap { index -> [GymMapBoulder] in
            let shape = parts[index].shape.map { points($0).map(\.cg) }
            let box = shape.map(GymMapGeometry.box) ?? .zero
            var spots: [CGPoint] = []
            for row in 1..<6 {
                for column in 1..<4 {
                    let p = CGPoint(x: box.minX + box.width * CGFloat(column) / 4, y: box.minY + box.height * CGFloat(row) / 6)
                    if GymMapGeometry.room(shape ?? [], p) > 0.5 {
                        spots.append(p)
                    }
                }
            }
            return standing(index).enumerated().map { number, boulder in
                var place = spots.isEmpty ? nil : spots[number * max(1, spots.count / parts[index].count) % spots.count]
                if parts[index].name == "Mushroom", number == 1 {
                    place = CGPoint(x: box.maxX + 2, y: box.minY)
                }
                return GymMapBoulder(
                    id: boulder.id, sectionId: id("e1", index), name: boulder.name, grade: boulder.grade,
                    holdColor: boulder.holdColor, setOn: boulder.setOn,
                    place: place.map { GymMapPoint(x: $0.x, y: $0.y) }, myBest: boulder.myBest,
                    tags: sampleTags(boulder.id))
            }
        }
    }
}
