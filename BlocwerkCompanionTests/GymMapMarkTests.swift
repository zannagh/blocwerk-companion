import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The marks for sent and flashed boulders: what is read, how many checks, the dimmed colour and whose dots carry them.
@MainActor
struct GymMapMarkTests {
    private typealias Samples = GymMapSamples

    /// The samples' map with the dot inside the cave flashed.
    private static let flashed = GymMapSamples.json.replacingOccurrences(
        of: #""place":{"x":2,"y":2}"#, with: #""place":{"x":2,"y":2},"myBest":"Flash""#)

    @Test(arguments: [
        (#","myBest":"Attempt""#, AscentType.attempt), (#","myBest":"Send""#, .send), (#","myBest":"Flash""#, .flash),
        ("", nil), (#","myBest":null"#, nil), (#","myBest":"Onsight""#, nil), (#","myBest":2"#, nil),
    ] as [(String, AscentType?)])
    func theBestLogIsReadAndNeverFails(field: String, best: AscentType?) throws {
        let json = """
            {"id":"\(Samples.id("d001"))","sectionId":"\(Samples.cave)","name":"B","grade":"6A","holdColor":"red",
             "setOn":null,"place":null\(field)}
            """
        let boulder = try JSONDecoder().decode(GymMapBoulder.self, from: Data(json.utf8))
        #expect(boulder.myBest == best && boulder.grade == "6A")
    }

    @Test func aFlashHasTwoChecksAndASendOne() {
        #expect(GymMapDot.checks(for: .flash) == 2 && GymMapDot.checks(for: .send) == 1)
        #expect(GymMapDot.checks(for: .attempt) == 0 && GymMapDot.checks(for: nil) == 0)
    }

    @Test func aDoneDotIsMixedWithTheFloor() {
        // Black on the light floor, 40 % of FBFAF7; orange on the dark one, 60 % of FF8000 and 40 % of 1C1C2B.
        #expect(GymMapDot.dimmed(0x000000, on: 0xFBFAF7) == 0x646463)
        #expect(GymMapDot.dimmed(0xFF8000, on: 0x1C1C2B) == 0xA45811)
    }

    @Test func theGymsAndTheSectionsDotsCarryTheirChecks() async throws {
        let answer = Data(Self.flashed.utf8)
        let (session, base) = StubURLProtocol.session { _ in (200, answer) }
        let service = APIGymService(client: APIClient(baseURL: base, session: session))
        let page = GymMapModel(gymId: Samples.gym, service: service)
        page.sections = Samples.sections
        await page.load()
        let floor = try #require(page.floor)
        #expect(page.dots(of: floor).map(\.checks) == [2])

        let piece = SectionMapModel(gymId: Samples.gym, sectionId: Samples.cave, service: service)
        let listed = SectionBoulder(
            id: Samples.id("d001"), name: "B", grade: "6A", holdColor: "red", setOn: nil, rule: nil, isTakenDown: false,
            myBest: .send)
        await piece.load(for: SectionBoulders(
            id: Samples.cave, name: "Cave", isClosed: false, hasArchive: false, boulders: [listed]))
        #expect(piece.dots(of: [listed], reader: GradeReader()).map(\.checks) == [1])
    }

    @Test func aVisitorsDotsHaveNone() async throws {
        let (api, _) = VisitorGymSamples.api()
        let visitor = VisitorGymModel(gymId: Samples.gym, api: api)
        await visitor.load()
        visitor.map.open(Samples.cave)
        let section = try #require(try await visitor.service.boulders(of: Samples.cave, in: Samples.gym, archived: false))
        let floor = try #require(visitor.map.floor)
        #expect(visitor.map.dots(of: floor).map(\.checks) == [0])

        let piece = SectionMapModel(gymId: Samples.gym, sectionId: Samples.cave, service: visitor.service)
        await piece.load(for: section)
        #expect(piece.dots(of: section.boulders, reader: GradeReader()).map(\.checks) == [0])
    }
}
